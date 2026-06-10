class AutoOfflineDriversJob
  @queue = :driver_availability

  def self.perform
    online_ids = REDIS_POOL.with { |r| r.smembers(DriverAvailabilityService::ONLINE_SET) }
    return if online_ids.empty?

    stale_ids = online_ids.select do |driver_id|
      REDIS_POOL.with { |r| r.get(DriverAvailabilityService.last_seen_key(driver_id)).nil? }
    end

    return if stale_ids.empty?

    partners = DeliveryPartner.where(id: stale_ids, is_online: true)
    partners.each do |partner|
      DriverAvailabilityService.go_offline(partner)
      Rails.logger.warn("[AutoOfflineDriversJob] Force-offlined driver #{partner.id} — heartbeat expired")
    end

    Rails.logger.info("[AutoOfflineDriversJob] Processed #{online_ids.size} online drivers, offlined #{partners.size}")
  end
end
