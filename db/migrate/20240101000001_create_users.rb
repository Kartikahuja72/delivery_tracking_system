class CreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      t.string  :email,           null: false
      t.string  :phone,           null: false
      t.string  :password_digest, null: false
      t.string  :role,            null: false
      t.boolean :is_active,       null: false, default: true
      t.datetime :phone_verified_at
      t.datetime :email_verified_at

      t.timestamps
    end

    add_index :users, :email, unique: true
    add_index :users, :phone, unique: true
    add_index :users, :role
  end
end
