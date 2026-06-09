REDIS_POOL = ConnectionPool.new(size: 10, timeout: 3) do
  Redis.new(url: ENV.fetch("REDIS_URL") { "redis://127.0.0.1:6379/0" })
end
