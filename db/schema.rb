# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2024_01_03_000001) do
  create_table "customers", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.decimal "wallet_balance", precision: 10, scale: 2, default: "0.0"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_customers_on_user_id", unique: true
  end

  create_table "delivery_partners", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "phone", null: false
    t.string "vehicle_type", null: false
    t.string "vehicle_number"
    t.boolean "is_active", default: false, null: false
    t.boolean "is_online", default: false, null: false
    t.boolean "is_available", default: true, null: false
    t.integer "current_order_count", default: 0, null: false
    t.integer "max_order_capacity", default: 2, null: false
    t.decimal "acceptance_rate", precision: 5, scale: 2, default: "100.0"
    t.decimal "completion_rate", precision: 5, scale: 2, default: "100.0"
    t.decimal "avg_rating", precision: 3, scale: 2, default: "0.0"
    t.integer "total_deliveries", default: 0
    t.datetime "last_seen_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["is_online", "is_active"], name: "index_delivery_partners_on_is_online_and_is_active"
    t.index ["user_id"], name: "index_delivery_partners_on_user_id", unique: true
  end

  create_table "driver_locations", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "delivery_partner_id", null: false
    t.decimal "latitude", precision: 10, scale: 7, null: false
    t.decimal "longitude", precision: 10, scale: 7, null: false
    t.decimal "bearing", precision: 5, scale: 2
    t.decimal "speed_kmh", precision: 6, scale: 2
    t.integer "accuracy_meters"
    t.datetime "captured_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["captured_at"], name: "index_driver_locations_on_captured_at"
    t.index ["delivery_partner_id"], name: "index_driver_locations_on_delivery_partner_id", unique: true
  end

  create_table "location_histories", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "delivery_partner_id", null: false
    t.decimal "latitude", precision: 10, scale: 7, null: false
    t.decimal "longitude", precision: 10, scale: 7, null: false
    t.float "bearing"
    t.float "speed_kmh"
    t.integer "accuracy_meters"
    t.datetime "captured_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["delivery_partner_id", "captured_at"], name: "idx_on_delivery_partner_id_captured_at_2398ec9285"
    t.index ["delivery_partner_id"], name: "index_location_histories_on_delivery_partner_id"
  end

  create_table "merchants", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.text "description"
    t.string "phone", null: false
    t.string "address_line1", null: false
    t.string "city", null: false
    t.string "state", null: false
    t.string "pincode", null: false
    t.decimal "latitude", precision: 10, scale: 8, null: false
    t.decimal "longitude", precision: 11, scale: 8, null: false
    t.decimal "service_radius_km", precision: 5, scale: 2, default: "5.0"
    t.decimal "min_order_amount", precision: 10, scale: 2, default: "0.0"
    t.integer "avg_delivery_time", default: 30
    t.decimal "avg_rating", precision: 3, scale: 2, default: "0.0"
    t.integer "total_reviews", default: 0
    t.boolean "is_active", default: false, null: false
    t.boolean "is_open", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["is_active", "is_open"], name: "index_merchants_on_is_active_and_is_open"
    t.index ["latitude", "longitude"], name: "index_merchants_on_latitude_and_longitude"
    t.index ["user_id"], name: "index_merchants_on_user_id", unique: true
  end

  create_table "order_items", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.integer "menu_item_id", null: false
    t.string "name", null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.integer "quantity", null: false
    t.decimal "total_price", precision: 10, scale: 2, null: false
    t.json "customizations"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
  end

  create_table "order_status_logs", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.bigint "order_id", null: false
    t.string "status", null: false
    t.string "previous_status"
    t.bigint "changed_by_id"
    t.string "changed_by_type"
    t.text "note"
    t.datetime "created_at", null: false
    t.index ["order_id"], name: "index_order_status_logs_on_order_id"
  end

  create_table "orders", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "order_number", null: false
    t.bigint "customer_id", null: false
    t.bigint "merchant_id", null: false
    t.bigint "delivery_partner_id"
    t.string "status", default: "placed", null: false
    t.decimal "subtotal", precision: 10, scale: 2, null: false
    t.decimal "delivery_fee", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "tax_amount", precision: 10, scale: 2, default: "0.0", null: false
    t.decimal "discount_amount", precision: 10, scale: 2, default: "0.0"
    t.decimal "total_amount", precision: 10, scale: 2, null: false
    t.string "payment_method", null: false
    t.string "payment_status", default: "pending", null: false
    t.text "special_instructions"
    t.string "delivery_address", null: false
    t.decimal "delivery_latitude", precision: 10, scale: 8, null: false
    t.decimal "delivery_longitude", precision: 11, scale: 8, null: false
    t.datetime "estimated_delivery_at"
    t.datetime "delivered_at"
    t.datetime "cancelled_at"
    t.text "cancellation_reason"
    t.string "cancelled_by"
    t.string "idempotency_key"
    t.integer "lock_version", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["customer_id", "status"], name: "index_orders_on_customer_id_and_status"
    t.index ["customer_id"], name: "index_orders_on_customer_id"
    t.index ["delivery_partner_id", "status"], name: "index_orders_on_delivery_partner_id_and_status"
    t.index ["delivery_partner_id"], name: "index_orders_on_delivery_partner_id"
    t.index ["idempotency_key"], name: "index_orders_on_idempotency_key", unique: true
    t.index ["merchant_id", "status"], name: "index_orders_on_merchant_id_and_status"
    t.index ["merchant_id"], name: "index_orders_on_merchant_id"
    t.index ["order_number"], name: "index_orders_on_order_number", unique: true
    t.index ["status", "created_at"], name: "index_orders_on_status_and_created_at"
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_unicode_ci", force: :cascade do |t|
    t.string "email", null: false
    t.string "phone", null: false
    t.string "password_digest", null: false
    t.string "role", null: false
    t.boolean "is_active", default: true, null: false
    t.datetime "phone_verified_at"
    t.datetime "email_verified_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["phone"], name: "index_users_on_phone", unique: true
    t.index ["role"], name: "index_users_on_role"
  end

  add_foreign_key "customers", "users"
  add_foreign_key "delivery_partners", "users"
  add_foreign_key "driver_locations", "delivery_partners"
  add_foreign_key "location_histories", "delivery_partners"
  add_foreign_key "merchants", "users"
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_status_logs", "orders"
  add_foreign_key "orders", "customers"
  add_foreign_key "orders", "delivery_partners"
  add_foreign_key "orders", "merchants"
end
