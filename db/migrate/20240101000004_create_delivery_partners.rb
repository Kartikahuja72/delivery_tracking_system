class CreateDeliveryPartners < ActiveRecord::Migration[8.0]
  def change
    create_table :delivery_partners do |t|
      t.references :user,                null: false, foreign_key: true, index: { unique: true }
      t.string     :first_name,          null: false
      t.string     :last_name,           null: false
      t.string     :phone,               null: false
      t.string     :vehicle_type,        null: false
      t.string     :vehicle_number
      t.boolean    :is_active,           null: false, default: false
      t.boolean    :is_online,           null: false, default: false
      t.boolean    :is_available,        null: false, default: true
      t.integer    :current_order_count, null: false, default: 0
      t.integer    :max_order_capacity,  null: false, default: 2
      t.decimal    :acceptance_rate,     precision: 5, scale: 2, default: 100.00
      t.decimal    :completion_rate,     precision: 5, scale: 2, default: 100.00
      t.decimal    :avg_rating,          precision: 3, scale: 2, default: 0.00
      t.integer    :total_deliveries,    default: 0
      t.datetime   :last_seen_at

      t.timestamps
    end

    add_index :delivery_partners, [ :is_online, :is_active ]
  end
end
