admin = User.find_or_initialize_by(email: "admin@delivery.com")

if admin.new_record?
  admin.assign_attributes(
    phone:                 "9000000000",
    role:                  "admin",
    password:              "Admin@123456",
    password_confirmation: "Admin@123456",
    is_active:             true
  )
  admin.save!
  puts "Admin created: #{admin.email}"
else
  puts "Admin already exists: #{admin.email}"
end
