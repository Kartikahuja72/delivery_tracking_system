class OrderItem < ApplicationRecord
  belongs_to :order

  validates :name,        presence: true
  validates :price,       presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :quantity,    presence: true, numericality: { greater_than: 0, only_integer: true }
  validates :total_price, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :menu_item_id, presence: true

  before_validation :calculate_total_price

  private

  def calculate_total_price
    self.total_price = price.to_d * quantity.to_i if price.present? && quantity.present?
  end
end
