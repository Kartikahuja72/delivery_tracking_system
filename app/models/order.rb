class Order < ApplicationRecord
  include AASM

  belongs_to :customer
  belongs_to :merchant
  belongs_to :delivery_partner, optional: true
  has_many   :order_items,       dependent: :destroy
  has_many   :order_status_logs, dependent: :destroy

  PAYMENT_METHODS = %w[cod card upi wallet].freeze
  PAYMENT_STATUSES = %w[pending paid failed refunded].freeze

  validates :order_number,      presence: true, uniqueness: true
  validates :subtotal,          presence: true, numericality: { greater_than: 0 }
  validates :total_amount,      presence: true, numericality: { greater_than: 0 }
  validates :payment_method,    presence: true, inclusion: { in: PAYMENT_METHODS }
  validates :payment_status,    presence: true, inclusion: { in: PAYMENT_STATUSES }
  validates :delivery_address,  presence: true
  validates :delivery_latitude, presence: true
  validates :delivery_longitude, presence: true

  aasm column: :status do
    state :placed, initial: true
    state :confirmed
    state :preparing
    state :ready_for_pickup
    state :driver_assigned
    state :picked_up
    state :out_for_delivery
    state :delivered
    state :cancelled

    event :confirm do
      transitions from: :placed, to: :confirmed
      after { log_status_change and publish_order_event("order.confirmed") }
    end

    event :start_preparing do
      transitions from: :confirmed, to: :preparing
      after { log_status_change and publish_order_event("order.preparing") }
    end

    event :mark_ready do
      transitions from: :preparing, to: :ready_for_pickup
      after { log_status_change and publish_order_event("order.ready_for_pickup") }
    end

    event :assign_driver do
      transitions from: :ready_for_pickup, to: :driver_assigned
      after { log_status_change and publish_order_event("order.driver_assigned") }
    end

    event :pickup do
      transitions from: :driver_assigned, to: :picked_up
      after do
        log_status_change
        publish_order_event("order.picked_up")
        increment_driver_order_count
      end
    end

    event :start_delivery do
      transitions from: :picked_up, to: :out_for_delivery
      after { log_status_change and publish_order_event("order.out_for_delivery") }
    end

    event :deliver do
      transitions from: :out_for_delivery, to: :delivered
      after do
        log_status_change
        update!(delivered_at: Time.current, payment_status: payment_method == "cod" ? "paid" : payment_status)
        publish_order_event("order.delivered")
        decrement_driver_order_count
      end
    end

    event :cancel do
      transitions from: %i[placed confirmed preparing], to: :cancelled
      after do
        update!(cancelled_at: Time.current)
        log_status_change
        publish_order_event("order.cancelled")
      end
    end
  end

  before_validation :generate_order_number, on: :create

  private

  def generate_order_number
    return if order_number.present?
    self.order_number = "ORD-#{Time.now.strftime('%Y%m%d')}-#{SecureRandom.alphanumeric(5).upcase}"
  end

  def log_status_change
    order_status_logs.create!(
      status:          aasm.current_state.to_s,
      previous_status: aasm.from_state.to_s,
      created_at:      Time.current
    )
  end

  def publish_order_event(event_type)
    KafkaProducerService.publish(
      topic:   :order_events,
      key:     id.to_s,
      payload: {
        event_type: event_type,
        order_id:   id,
        status:     status,
        customer_id: customer_id,
        merchant_id: merchant_id,
        delivery_partner_id: delivery_partner_id,
        total_amount: total_amount,
        timestamp:   Time.current.to_i
      }
    )
  end

  def increment_driver_order_count
    return unless delivery_partner_id
    delivery_partner.increment!(:current_order_count)
    REDIS_POOL.with { |r| r.incr("driver:order_count:#{delivery_partner_id}") }
  end

  def decrement_driver_order_count
    return unless delivery_partner_id
    delivery_partner.decrement!(:current_order_count)
    REDIS_POOL.with { |r| r.decr("driver:order_count:#{delivery_partner_id}") }
  end
end
