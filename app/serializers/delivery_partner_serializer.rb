class DeliveryPartnerSerializer < ActiveModel::Serializer
  attributes :id, :first_name, :last_name, :phone, :vehicle_type,
             :is_online, :avg_rating, :total_deliveries
end
