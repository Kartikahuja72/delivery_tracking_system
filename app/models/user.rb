class User < ApplicationRecord
  has_secure_password

  ROLES = %w[customer merchant delivery_partner admin].freeze

  has_one :customer,         dependent: :destroy
  has_one :merchant,         dependent: :destroy
  has_one :delivery_partner, dependent: :destroy

  validates :email,    presence: true, uniqueness: { case_sensitive: false },
                       format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :phone,    presence: true, uniqueness: true,
                       format: { with: /\A[6-9]\d{9}\z/, message: "must be a valid 10-digit Indian mobile number" }
  validates :role,     presence: true, inclusion: { in: ROLES }

  before_save :downcase_email

  def customer?        = role == "customer"
  def merchant?        = role == "merchant"
  def delivery_partner? = role == "delivery_partner"
  def admin?           = role == "admin"

  private

  def downcase_email
    self.email = email.downcase
  end
end
