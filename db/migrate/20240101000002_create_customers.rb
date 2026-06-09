class CreateCustomers < ActiveRecord::Migration[8.0]
  def change
    create_table :customers do |t|
      t.references :user,       null: false, foreign_key: true, index: { unique: true }
      t.string     :first_name, null: false
      t.string     :last_name,  null: false
      t.decimal    :wallet_balance, precision: 10, scale: 2, default: 0.00

      t.timestamps
    end
  end
end
