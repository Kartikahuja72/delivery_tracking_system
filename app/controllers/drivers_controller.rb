class DriversController < ApplicationController
  before_action :require_admin_or_merchant!

  INDIA_LAT_RANGE = (6.0..37.6).freeze
  INDIA_LNG_RANGE = (68.0..97.5).freeze

  # GET /drivers/nearby
  def nearby
    lat       = params[:latitude].to_f
    lng       = params[:longitude].to_f
    radius_km = params.fetch(:radius_km, NearbyDriversService::DEFAULT_RADIUS_KM).to_f
    limit     = params.fetch(:limit,     NearbyDriversService::DEFAULT_LIMIT).to_i

    unless INDIA_LAT_RANGE.cover?(lat) && INDIA_LNG_RANGE.cover?(lng)
      return render json: { error: "Invalid coordinates — must be within India bounds" }, status: :unprocessable_entity
    end

    drivers = NearbyDriversService.search(
      latitude:  lat,
      longitude: lng,
      radius_km: radius_km,
      limit:     limit
    )

    render json: { drivers: drivers, count: drivers.size, radius_km: radius_km }
  end

  private

  def require_admin_or_merchant!
    require_role!("admin", "merchant")
  end
end
