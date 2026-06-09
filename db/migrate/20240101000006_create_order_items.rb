class CreateOrderItems < ActiveRecord::Migration[8.0]
  def change
    create_table :order_items do |t|
      t.references :order,        null: false, foreign_key: true
      t.integer    :menu_item_id, null: false
      t.string     :name,         null: false
      t.decimal    :price,        precision: 10, scale: 2, null: false
      t.integer    :quantity,     null: false
      t.decimal    :total_price,  precision: 10, scale: 2, null: false
      t.json       :customizations

      t.timestamps
    end
  end
end
