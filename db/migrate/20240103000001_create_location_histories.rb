class CreateLocationHistories < ActiveRecord::Migration[8.0]
  def change
    create_table :location_histories do |t|
      t.references :delivery_partner, null: false, foreign_key: true
      t.decimal  :latitude,        precision: 10, scale: 7, null: false
      t.decimal  :longitude,       precision: 10, scale: 7, null: false
      t.float    :bearing
      t.float    :speed_kmh
      t.integer  :accuracy_meters
      t.datetime :captured_at,     null: false

      t.timestamps
    end

    add_index :location_histories, [:delivery_partner_id, :captured_at]
  end
end
