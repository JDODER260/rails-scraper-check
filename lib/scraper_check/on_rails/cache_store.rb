# frozen_string_literal: true

require "active_support/cache"

module ScraperCheck
  module OnRails
    # Counting in Rails.cache: Redis, Memcached or Solid Cache.
    class CacheStore
      def initialize(cache) = @cache = cache

      def add(key, value, seconds) = @cache.write(key, value, raw: true, unless_exist: true, expires_in: seconds) ? true : false

      # A cache that is down gives nil here, and that must not look like a count.
      def incr(key, seconds) = @cache.increment(key, 1, expires_in: seconds) || raise(IOError, "the cache doesn't count")

      def get(key) = @cache.read(key, raw: true)&.to_s
      def set(key, value, seconds) = @cache.write(key, value, raw: true, expires_in: seconds)
      def delete(key) = @cache.delete(key)
    end
  end
end
