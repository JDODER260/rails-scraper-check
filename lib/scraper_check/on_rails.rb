# frozen_string_literal: true

require "rails"
require "scraper_check"
require_relative "on_rails/version"
require_relative "on_rails/cache_store"
require_relative "on_rails/middleware"
require_relative "on_rails/railtie"

module ScraperCheck
  # The check of a Rails site, with what can be found out by itself filled in.
  module OnRails
    # What programs are meant to use: health checks, Action Cable, and Active Storage's files.
    NOT_PAGES = %w[/up /cable /rails/].freeze

    class << self
      # The site's own Checker: ScraperCheck::OnRails.checker.robots_lines
      def checker = @checker ||= make(::Rails.application.config)

      def make(config)
        given = config.scraper_check.to_h.compact
        Checker.new(
          logger: ::Rails.logger, lists_file: ::Rails.root.join("storage/scraper_check/addresses.bin"), signed_in: method(:devise?),
          # Read only when the connection comes from this server, a private network or a proxy of yours, so nobody can make it up.
          address_header: "X-Forwarded-For", template: method(:page), **given,
          store: store(given[:store]),
          exempt_paths: NOT_PAGES + given.fetch(:exempt_paths, []),
          static_paths: [assets(config), *given.fetch(:static_paths, [])].compact,
          trusted_proxies: proxies(config) + given.fetch(:trusted_proxies, [])
        )
      end

      # Somebody Devise (or anything else on Warden) knows.
      def devise?(request) = !request.env["warden"]&.user.nil?

      # Turbo puts a page it fetched into the one that is there. This makes it open the check as a page of its own.
      def page(page) = page.html.sub("<head>", "<head>\n  <meta name=\"turbo-visit-control\" content=\"reload\">")

      private

      # Rails.cache, if all processes share it. The ones that don't are no better than the check's own memory.
      def store(given)
        return given unless given.nil? || given == :cache

        cache = ::Rails.cache
        alone = [ActiveSupport::Cache::MemoryStore, ActiveSupport::Cache::NullStore, ActiveSupport::Cache::FileStore].any? { |kind| cache.is_a?(kind) }
        CacheStore.new(cache) if cache && !alone
      end

      def assets(config)
        prefix = config.respond_to?(:assets) && config.assets&.prefix
        "#{prefix.chomp("/")}/" if prefix.is_a?(String) && prefix.match?(%r{\A/[^/]})
      end

      # The proxies Rails was told of, as far as they are networks.
      def proxies(config)
        Array(config.action_dispatch.trusted_proxies).filter_map do |proxy|
          case proxy
          when IPAddr then "#{proxy}/#{proxy.prefix}"
          when String then proxy
          end
        end
      end
    end
  end
end
