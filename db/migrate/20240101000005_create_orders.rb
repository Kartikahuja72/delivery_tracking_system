class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders do |t|
      t.string     :order_number,         null: false
      t.references :customer,             null: false, foreign_key: true
      t.references :merchant,             null: false, foreign_key: true
      t.references :delivery_partner,     foreign_key: true
      t.string     :status,               null: false, default: "placed"
      t.decimal    :subtotal,             precision: 10, scale: 2, null: false
      t.decimal    :delivery_fee,         precision: 10, scale: 2, null: false, default: 0.00
      t.decimal    :tax_amount,           precision: 10, scale: 2, null: false, default: 0.00
      t.decimal    :discount_amount,      precision: 10, scale: 2, default: 0.00
      t.decimal    :total_amount,         precision: 10, scale: 2, null: false
      t.string     :payment_method,       null: false
      t.string     :payment_status,       null: false, default: "pending"
      t.text       :special_instructions
      t.string     :delivery_address,     null: false
      t.decimal    :delivery_latitude,    precision: 10, scale: 8, null: false
      t.decimal    :delivery_longitude,   precision: 11, scale: 8, null: false
      t.datetime   :estimated_delivery_at
      t.datetime   :delivered_at
      t.datetime   :cancelled_at
      t.text       :cancellation_reason
      t.string     :cancelled_by
      t.string     :idempotency_key
      t.integer    :lock_version,         default: 0

      t.timestamps
    end

    add_index :orders, :order_number,     unique: true
    add_index :orders, :idempotency_key,  unique: true
    add_index :orders, [ :customer_id, :status ]
    add_index :orders, [ :merchant_id, :status ]
    add_index :orders, [ :delivery_partner_id, :status ]
    add_index :orders, [ :status, :created_at ]
  end
end
