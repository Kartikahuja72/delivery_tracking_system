class CreateMerchants < ActiveRecord::Migration[8.0]
  def change
    create_table :merchants do |t|
      t.references :user,              null: false, foreign_key: true, index: { unique: true }
      t.string     :name,              null: false
      t.text       :description
      t.string     :phone,             null: false
      t.string     :address_line1,     null: false
      t.string     :city,              null: false
      t.string     :state,             null: false
      t.string     :pincode,           null: false
      t.decimal    :latitude,          precision: 10, scale: 8, null: false
      t.decimal    :longitude,         precision: 11, scale: 8, null: false
      t.decimal    :service_radius_km, precision: 5,  scale: 2, default: 5.00
      t.decimal    :min_order_amount,  precision: 10, scale: 2, default: 0.00
      t.integer    :avg_delivery_time, default: 30
      t.decimal    :avg_rating,        precision: 3,  scale: 2, default: 0.00
      t.integer    :total_reviews,     default: 0
      t.boolean    :is_active,         null: false, default: false
      t.boolean    :is_open,           null: false, default: false

      t.timestamps
    end

    add_index :merchants, [ :is_active, :is_open ]
    add_index :merchants, [ :latitude, :longitude ]
  end
end
