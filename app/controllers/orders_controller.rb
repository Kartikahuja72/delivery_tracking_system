class OrdersController < ApplicationController
  before_action :set_order,              only: %i[show update_status cancel]
  before_action :authorize_order_access!, only: %i[show update_status cancel]

  def index
    @orders = case @current_user.role
              when "customer"
                Order.where(customer_id: @current_user.customer.id)
              when "merchant"
                Order.where(merchant_id: @current_user.merchant.id)
              when "delivery_partner"
                Order.where(delivery_partner_id: @current_user.delivery_partner.id)
              when "admin"
                Order.all
              end

    @orders = @orders.order(created_at: :desc).page(params[:page]).per(params[:per_page])
    render json: @orders, each_serializer: OrderSerializer, meta: pagination_meta(@orders)
  end

  def show
    render json: @order, serializer: OrderSerializer
  end

  def create
    require_role! "customer"

    if params[:idempotency_key].present?
      existing = Order.find_by(idempotency_key: params[:idempotency_key])
      # return render json: {"Order already exist "}, status: :ok
      return render json: existing, serializer: OrderSerializer, status: :ok if existing
    end

    merchant = Merchant.find(order_params[:merchant_id])

    unless merchant.is_active && merchant.is_open
      return render json: { error: "Merchant is not accepting orders right now" },
                    status: :unprocessable_entity
    end

    items_data = params[:items]
    if items_data.blank?
      return render json: { error: "Order must have at least one item" }, status: :unprocessable_entity
    end

    ActiveRecord::Base.transaction do
      subtotal     = calculate_subtotal(items_data)
      delivery_fee = 20.00
      tax_amount   = (subtotal * 0.05).round(2)
      total        = subtotal + delivery_fee + tax_amount - params[:discount_amount].to_d

      @order = Order.create!(
        customer:             @current_user.customer,
        merchant:             merchant,
        subtotal:             subtotal,
        delivery_fee:         delivery_fee,
        tax_amount:           tax_amount,
        discount_amount:      params[:discount_amount].to_d,
        total_amount:         total,
        payment_method:       order_params[:payment_method],
        special_instructions: order_params[:special_instructions],
        delivery_address:     order_params[:delivery_address],
        delivery_latitude:    order_params[:delivery_latitude],
        delivery_longitude:   order_params[:delivery_longitude],
        idempotency_key:      params[:idempotency_key]
      )

      build_order_items(@order, items_data)

      @order.order_status_logs.create!(
        status:     "placed",
        created_at: Time.current
      )
    end

    KafkaProducerService.publish(
      topic:   :order_events,
      key:     @order.id.to_s,
      payload: { event_type: "order.placed", order_id: @order.id, timestamp: Time.current.to_i }
    )

    render json: @order, serializer: OrderSerializer, status: :created
  end

  def update_status
    transition = params[:status]
    result     = perform_transition(@order, transition)

    if result[:success]
      render json: @order.reload, serializer: OrderSerializer
    else
      render json: { error: result[:error] }, status: :unprocessable_entity
    end
  end

  def cancel
    reason       = params[:reason]
    cancelled_by = @current_user.role

    unless @order.may_cancel?
      return render json: { error: "Order cannot be cancelled at this stage" },
                    status: :unprocessable_entity
    end

    @order.update!(cancellation_reason: reason, cancelled_by: cancelled_by)
    @order.cancel!

    render json: @order.reload, serializer: OrderSerializer
  end

  private

  def set_order
    @order = Order.find(params[:id])
  end

  def order_params
    params.require(:order).permit(
      :merchant_id, :payment_method, :special_instructions,
      :delivery_address, :delivery_latitude, :delivery_longitude
    )
  end

  def authorize_order_access!
    allowed = case @current_user.role
              when "customer"
                @order.customer_id == @current_user.customer&.id
              when "merchant"
                @order.merchant_id == @current_user.merchant&.id
              when "delivery_partner"
                @order.delivery_partner_id.nil? || @order.delivery_partner_id == @current_user.delivery_partner&.id
              when "admin"
                true
              end

    raise AuthorizationError, "Access denied" unless allowed
  end

  def calculate_subtotal(items_data)
    items_data.sum { |item| item[:price].to_d * item[:quantity].to_i }
  end

  def build_order_items(order, items_data)
    items_data.each do |item|
      order.order_items.create!(
        menu_item_id:   item[:menu_item_id],
        name:           item[:name],
        price:          item[:price].to_d,
        quantity:       item[:quantity].to_i,
        customizations: item[:customizations]
      )
    end
  end

  TRANSITION_MAP = {
    "confirmed"        => :confirm,
    "preparing"        => :start_preparing,
    "ready_for_pickup" => :mark_ready,
    "driver_assigned"  => :assign_driver,
    "picked_up"        => :pickup,
    "out_for_delivery" => :start_delivery,
    "delivered"        => :deliver
  }.freeze

  def perform_transition(order, status)
    event = TRANSITION_MAP[status]
    return { success: false, error: "Invalid status: #{status}" } unless event

    allowed = allowed_roles_for_transition(status)
    unless allowed.include?(@current_user.role)
      return { success: false, error: "You cannot perform this action" }
    end

    if order.send(:"may_#{event}?")
      order.send(:"#{event}!")
      { success: true }
    else
      { success: false, error: "Cannot transition from '#{order.status}' to '#{status}'" }
    end
  rescue AASM::InvalidTransition => e
    { success: false, error: e.message }
  end

  def allowed_roles_for_transition(status)
    case status
    when "confirmed", "preparing", "ready_for_pickup"
      %w[merchant admin]
    when "driver_assigned"
      %w[admin]
    when "picked_up", "out_for_delivery", "delivered"
      %w[delivery_partner admin]
    else
      %w[admin]
    end
  end
end
