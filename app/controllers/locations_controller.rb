class LocationsController < ApplicationController
  before_action :require_delivery_partner!

  INDIA_LAT_RANGE = (6.0..37.6).freeze
  INDIA_LNG_RANGE = (68.0..97.5).freeze
  MAX_ACCURACY_METERS = 100
  MAX_PING_AGE_SECONDS = 30

  # POST /locations
  def create
    lat          = params[:latitude].to_f
    lng          = params[:longitude].to_f
    accuracy     = params[:accuracy_meters].to_f
    speed_kmh    = params[:speed_kmh]
    bearing      = params[:bearing]
    captured_at  = params[:captured_at]

    errors = validate_location(lat, lng, accuracy, captured_at)
    return render json: { errors: errors }, status: :unprocessable_entity if errors.any?

    KafkaProducerService.publish(
      topic:   :location_updates,
      key:     @delivery_partner.id.to_s,
      payload: {
        driver_id:       @delivery_partner.id,
        vehicle_type:    @delivery_partner.vehicle_type,
        latitude:        lat,
        longitude:       lng,
        accuracy_meters: accuracy,
        speed_kmh:       speed_kmh&.to_f,
        bearing:         bearing&.to_f,
        captured_at:     captured_at,
        published_at:    Time.current.to_i
      }
    )

    head :no_content
    # head :no_content = HTTP 204, no body. Fastest possible response — no JSON 
    # serialization, no DB query, nothing. The consumer handles everything else
    # asynchronously.


  end

  private

  def require_delivery_partner!
    require_role! "delivery_partner"
    @delivery_partner = @current_user.delivery_partner
    render json: { error: "Delivery partner profile not found" }, status: :not_found unless @delivery_partner
  end

  def validate_location(lat, lng, accuracy, captured_at)
    errors = []

    errors << "latitude is out of India bounds"  unless INDIA_LAT_RANGE.cover?(lat)
    errors << "longitude is out of India bounds" unless INDIA_LNG_RANGE.cover?(lng)
    errors << "accuracy_meters must be less than #{MAX_ACCURACY_METERS}" if accuracy > MAX_ACCURACY_METERS

    if captured_at.present?
      ts = Time.at(captured_at.to_i) rescue nil
      errors << "captured_at is missing or invalid" unless ts
      errors << "location ping is stale (older than #{MAX_PING_AGE_SECONDS}s)" if ts && Time.current - ts > MAX_PING_AGE_SECONDS
    else
      errors << "captured_at is required"
    end

    errors
  end
end
