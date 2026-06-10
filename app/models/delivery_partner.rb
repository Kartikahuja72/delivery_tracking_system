class DeliveryPartner < ApplicationRecord
  belongs_to :user
  has_many   :orders, dependent: :restrict_with_error
  has_one    :driver_location, dependent: :destroy

  VEHICLE_TYPES = %w[bike bicycle car scooter].freeze

  validates :first_name,    presence: true
  validates :last_name,     presence: true
  validates :phone,         presence: true
  validates :vehicle_type,  presence: true, inclusion: { in: VEHICLE_TYPES }
  validates :user_id,       uniqueness: true

  def full_name
    "#{first_name} #{last_name}"
  end

  def at_capacity?
    current_order_count >= max_order_capacity
  end

  def available_for_assignment?
    is_active && is_online && is_available && !at_capacity?
  end
end
