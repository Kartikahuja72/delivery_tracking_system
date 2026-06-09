class Merchant < ApplicationRecord
  belongs_to :user
  has_many   :orders, dependent: :restrict_with_error

  validates :name,          presence: true
  validates :phone,         presence: true
  validates :address_line1, presence: true
  validates :city,          presence: true
  validates :state,         presence: true
  validates :pincode,       presence: true
  validates :latitude,      presence: true,
                            numericality: { greater_than_or_equal_to: -90,  less_than_or_equal_to: 90 }
  validates :longitude,     presence: true,
                            numericality: { greater_than_or_equal_to: -180, less_than_or_equal_to: 180 }
  validates :user_id,       uniqueness: true

  scope :active_and_open, -> { where(is_active: true, is_open: true) }
end
