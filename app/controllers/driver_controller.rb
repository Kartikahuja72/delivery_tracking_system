class DriverController < ApplicationController
  before_action :require_delivery_partner!

  # POST /driver/go_online
  def go_online
    lat = params[:latitude]
    lng = params[:longitude]

    if lat.blank? || lng.blank?
      return render json: { error: "latitude and longitude are required" }, status: :unprocessable_entity
    end

    DriverAvailabilityService.go_online(
      @delivery_partner,
      latitude:  lat.to_f,
      longitude: lng.to_f
    )

    render json: {
      message:    "You are now online",
      is_online:  true,
      latitude:   lat.to_f,
      longitude:  lng.to_f
    }
  end

  # POST /driver/go_offline
  def go_offline
    DriverAvailabilityService.go_offline(@delivery_partner)

    render json: {
      message:   "You are now offline",
      is_online: false
    }
  end

  # PATCH /driver/heartbeat
  def heartbeat
    lat = params[:latitude]
    lng = params[:longitude]

    DriverAvailabilityService.heartbeat(
      @delivery_partner,
      latitude:  lat&.to_f,
      longitude: lng&.to_f
    )

    render json: { message: "Heartbeat received", timestamp: Time.current.to_i }
  end

  private

  def require_delivery_partner!
    require_role! "delivery_partner"
    @delivery_partner = @current_user.delivery_partner

    unless @delivery_partner
      render json: { error: "Delivery partner profile not found" }, status: :not_found
    end
  end
end
