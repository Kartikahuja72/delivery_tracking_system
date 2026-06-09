class OrderStatusLog < ApplicationRecord
  belongs_to :order

  validates :status, presence: true
end
