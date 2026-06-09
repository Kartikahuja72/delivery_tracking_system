class CreateOrderStatusLogs < ActiveRecord::Migration[8.0]
  def change
    create_table :order_status_logs do |t|
      t.references :order,          null: false, foreign_key: true
      t.string     :status,         null: false
      t.string     :previous_status
      t.bigint     :changed_by_id
      t.string     :changed_by_type
      t.text       :note

      t.datetime :created_at, null: false
    end
  end
end
