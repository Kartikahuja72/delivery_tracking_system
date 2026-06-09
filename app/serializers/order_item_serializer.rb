class OrderItemSerializer < ActiveModel::Serializer
  attributes :id, :menu_item_id, :name, :price, :quantity, :total_price, :customizations
end
