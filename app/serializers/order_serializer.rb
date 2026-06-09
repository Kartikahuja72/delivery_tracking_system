class OrderSerializer < ActiveModel::Serializer
  attributes :id, :order_number, :status, :payment_method, :payment_status,
             :subtotal, :delivery_fee, :tax_amount, :discount_amount, :total_amount,
             :special_instructions, :delivery_address,
             :delivery_latitude, :delivery_longitude,
             :estimated_delivery_at, :delivered_at,
             :cancelled_at, :cancellation_reason, :cancelled_by,
             :created_at, :updated_at

  belongs_to :merchant, serializer: MerchantSerializer
  belongs_to :delivery_partner, serializer: DeliveryPartnerSerializer, if: -> { object.delivery_partner.present? }
  has_many   :order_items, serializer: OrderItemSerializer
end
