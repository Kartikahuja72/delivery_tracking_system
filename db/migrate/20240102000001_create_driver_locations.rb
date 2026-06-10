class CreateDriverLocations < ActiveRecord::Migration[8.0]
  def change
    create_table :driver_locations do |t|
      t.references :delivery_partner, null: false, foreign_key: true, index: { unique: true }
      t.decimal :latitude,         precision: 10, scale: 7, null: false
      t.decimal :longitude,        precision: 10, scale: 7, null: false
      t.decimal :bearing,          precision: 5,  scale: 2
      t.decimal :speed_kmh,        precision: 6,  scale: 2
      t.integer :accuracy_meters
      t.datetime :captured_at,     null: false
      t.timestamps
    end

    add_index :driver_locations, :captured_at
  end
end
