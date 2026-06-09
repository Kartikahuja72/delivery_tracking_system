class MerchantSerializer < ActiveModel::Serializer
  attributes :id, :name, :phone, :address_line1, :city, :state, :pincode,
             :latitude, :longitude, :service_radius_km, :min_order_amount,
             :avg_delivery_time, :avg_rating, :total_reviews, :is_active, :is_open
end
