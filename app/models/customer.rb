class Customer < ApplicationRecord
  belongs_to :user
  has_many   :orders, dependent: :restrict_with_error

  validates :first_name, presence: true
  validates :last_name,  presence: true
  validates :user_id,    uniqueness: true

  def full_name
    "#{first_name} #{last_name}"
  end
end
