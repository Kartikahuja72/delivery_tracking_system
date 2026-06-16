namespace :phase3 do
  desc "Create test data for Phase 3 and print tokens + IDs"
  task setup: :environment do
    puts "\n==============================="
    puts "  Phase 3 — Test Setup"
    puts "===============================\n\n"

    # ── Admin ─────────────────────────────────────────────────────────────────
    admin      = User.find_by!(email: "admin@delivery.com")
    admin_jti  = SecureRandom.uuid
    admin_tok  = JwtService.encode_access(user_id: admin.id, jti: admin_jti, role: admin.role)

    # ── Customer ──────────────────────────────────────────────────────────────
    cu = User.find_or_initialize_by(email: "p3customer@test.com")
    if cu.new_record?
      cu.password = "Test@123456"
      cu.role     = "customer"
      cu.phone    = "9000000001"
      cu.save!
    end
    customer = cu.customer || Customer.create!(user: cu, first_name: "Phase3", last_name: "Customer")
    cu_jti   = SecureRandom.uuid
    cu_tok   = JwtService.encode_access(user_id: cu.id, jti: cu_jti, role: cu.role)

    # ── Delivery Partner ──────────────────────────────────────────────────────
    du = User.find_or_initialize_by(email: "p3driver@test.com")
    if du.new_record?
      du.password = "Test@123456"
      du.role     = "delivery_partner"
      du.phone    = "9000000003"
      du.save!
    end
    dp = du.delivery_partner || DeliveryPartner.create!(
      user:         du,
      first_name:   "Phase3",
      last_name:    "Driver",
      phone:        "9000000003",
      vehicle_type: "bike",
      is_active:    true,
      is_online:    false,
      is_available: true
    )
    du_jti = SecureRandom.uuid
    du_tok = JwtService.encode_access(user_id: du.id, jti: du_jti, role: du.role)

    # ── Merchant ──────────────────────────────────────────────────────────────
    mu = User.find_or_initialize_by(email: "p3merchant@test.com")
    if mu.new_record?
      mu.password = "Test@123456"
      mu.role     = "merchant"
      mu.phone    = "9000000004"
      mu.save!
    end
    merchant = mu.merchant || Merchant.create!(
      user: mu, name: "Phase3 Restaurant", phone: "9000000004",
      address_line1: "123 MG Road", city: "Bangalore",
      state: "Karnataka", pincode: "560001",
      latitude: 12.9716, longitude: 77.5946,
      is_active: true, is_open: true
    )

    # ── Order — advance to driver_assigned ────────────────────────────────────
    active_statuses = %w[placed confirmed preparing ready_for_pickup driver_assigned picked_up out_for_delivery]
    order = Order.find_by(customer_id: customer.id, status: active_statuses)

    unless order
      order = Order.create!(
        customer_id:        customer.id,
        merchant_id:        merchant.id,
        delivery_address:   "456 Indiranagar, Bangalore",
        delivery_latitude:  12.9784,
        delivery_longitude: 77.6408,
        subtotal:           200.0,
        delivery_fee:       30.0,
        tax_amount:         10.0,
        total_amount:       240.0,
        payment_method:     "cod",
        idempotency_key:    SecureRandom.uuid
      )
    end

    if %w[placed confirmed preparing ready_for_pickup].include?(order.status)
      order.confirm!         if order.may_confirm?
      order.start_preparing! if order.may_start_preparing?
      order.mark_ready!      if order.may_mark_ready?
      if order.may_assign_driver?
        order.update_columns(delivery_partner_id: dp.id)
        order.assign_driver!
      end
    end

    order.reload

    # ── Driver online with starting location ──────────────────────────────────
    DriverAvailabilityService.go_online(dp, latitude: 12.9716, longitude: 77.5946)

    # ── Print ─────────────────────────────────────────────────────────────────
    puts "ORDER ID     : #{order.id}  (status: #{order.status})"
    puts "DRIVER ID    : #{dp.id}\n\n"
    puts "admin_token    = #{admin_tok}"
    puts "customer_token = #{cu_tok}"
    puts "driver_token   = #{du_tok}\n\n"
    puts "Tokens valid for 15 minutes. Re-run to refresh.\n\n"
    puts "── Next steps ──────────────────────────────────────────────────────"
    puts "1. Connect WebSocket as customer:"
    puts "   wscat -c 'ws://localhost:3000/cable?token=#{cu_tok}'"
    puts ""
    puts "2. Subscribe (paste into wscat):"
    puts "   {\"command\":\"subscribe\",\"identifier\":\"{\\\"channel\\\":\\\"TrackingChannel\\\",\\\"order_id\\\":#{order.id}}\"}"
    puts ""
    puts "3. Run simulation:"
    puts "   ruby scripts/simulate_driver.rb #{du_tok} #{order.id}"
    puts "────────────────────────────────────────────────────────────────────\n\n"
  end
end
