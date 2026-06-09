class AuthController < ApplicationController
  skip_before_action :authenticate_user!

  def register
    if params.dig(:user, :role) == "admin"
      return render json: { error: "Not allowed" }, status: :forbidden
    end

    ActiveRecord::Base.transaction do
      @user = User.new(user_params)
      @user.save!

      create_profile!(@user)
    end

    tokens = issue_tokens(@user)
    render json: { message: "Registered successfully", user: user_response(@user) }.merge(tokens),
           status: :created
  rescue ActiveRecord::RecordInvalid => e
    render json: { errors: e.record.errors.full_messages }, status: :unprocessable_entity
  end

  def login
    @user = User.find_by(email: params[:email]&.downcase)

    unless @user&.authenticate(params[:password])
      return render json: { error: "Invalid email or password" }, status: :unauthorized
    end

    unless @user.is_active
      return render json: { error: "Account is deactivated" }, status: :forbidden
    end

    tokens = issue_tokens(@user)
    render json: { message: "Logged in successfully", user: user_response(@user) }.merge(tokens)
  end

  def refresh
    token   = params[:refresh_token]
    payload = JwtService.decode(token)

    unless payload[:type] == "refresh"
      return render json: { error: "Invalid token type" }, status: :unauthorized
    end

    if JwtService.blacklisted?(payload[:jti])
      return render json: { error: "Token revoked" }, status: :unauthorized
    end

    JwtService.blacklist!(payload[:jti], payload[:exp])
    user   = User.find(payload[:user_id])
    tokens = issue_tokens(user)

    render json: { message: "Tokens refreshed" }.merge(tokens)
  rescue AuthenticationError => e
    render json: { error: e.message }, status: :unauthorized
  end

  def logout
    token   = extract_token
    payload = JwtService.decode(token)
    JwtService.blacklist!(payload[:jti], payload[:exp])

    render json: { message: "Logged out successfully" }
  rescue AuthenticationError => e
    render json: { error: e.message }, status: :unauthorized
  end

  private

  def user_params
    params.require(:user).permit(:email, :phone, :password, :password_confirmation, :role)
  end

  def create_profile!(user)
    case user.role
    when "customer"
      Customer.create!(
        user:       user,
        first_name: params.dig(:profile, :first_name) || "User",
        last_name:  params.dig(:profile, :last_name)  || user.id.to_s
      )
    when "merchant"
      Merchant.create!(
        user:          user,
        name:          params.dig(:profile, :name)          || "My Restaurant",
        phone:         params.dig(:profile, :phone)          || user.phone,
        address_line1: params.dig(:profile, :address_line1) || "TBD",
        city:          params.dig(:profile, :city)           || "TBD",
        state:         params.dig(:profile, :state)          || "TBD",
        pincode:       params.dig(:profile, :pincode)        || "000000",
        latitude:      params.dig(:profile, :latitude)       || 0.0,
        longitude:     params.dig(:profile, :longitude)      || 0.0
      )
    when "delivery_partner"
      DeliveryPartner.create!(
        user:         user,
        first_name:   params.dig(:profile, :first_name)   || "Driver",
        last_name:    params.dig(:profile, :last_name)     || user.id.to_s,
        phone:        params.dig(:profile, :phone)         || user.phone,
        vehicle_type: params.dig(:profile, :vehicle_type) || "bike"
      )
    end
  end

  def issue_tokens(user)
    jti_access  = SecureRandom.uuid
    jti_refresh = SecureRandom.uuid

    {
      access_token:  JwtService.encode_access(user_id: user.id, role: user.role, jti: jti_access),
      refresh_token: JwtService.encode_refresh(user_id: user.id, role: user.role, jti: jti_refresh)
    }
  end

  def user_response(user)
    {
      id:    user.id,
      email: user.email,
      phone: user.phone,
      role:  user.role
    }
  end
end
