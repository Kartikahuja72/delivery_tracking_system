class TrackingChannel < ApplicationCable::Channel
  def subscribed
    order_id = params[:order_id]
    order    = Order.find_by(id: order_id)

    unless order
      reject and return
    end

    # Only the customer who owns the order can subscribe
    unless current_user.role == "admin" ||
           (current_user.role == "customer" && order.customer_id == current_user.customer&.id)
      reject and return
    end

    # reject closes the channel subscription. Authorization: only the customer who owns 
    # that order (or admin) can subscribe. A customer can't subscribe to another customer's 
    # order tracking.

    stream_from "tracking:order_#{order_id}"

    # subscribes this WebSocket connection to that Redis pub/sub channel
    # When LocationUpdateConsumer broadcasts to this channel, ActionCable 
    # pushes it to all subscribed connections automatically.
  end

  def unsubscribed
    stop_all_streams
  end

  # Clean up when customer closes app or navigates away.
end
