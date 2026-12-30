# frozen_string_literal: true

module ScraperCheck
  module OnRails
    ASKING = "scraper_check.asking"

    # Asks. It is the last one before the routes, so that sessions, cookies and whoever is signed in are known.
    class Middleware
      def initialize(app)
        @app = app
        OnRails.checker # so that a mistake in the settings is an error when the site starts
      end

      def call(env)
        request = ActionDispatch::Request.new(env)
        nonce = -> { request.content_security_policy_nonce }
        answer = OnRails.checker.check(ScraperCheck::Middleware.request_from(env, native: request, nonce: nonce))
        return @app.call(env) unless answer

        env[ASKING] = answer.asking
        [answer.status, answer.headers.to_h, [answer.body]]
      end
    end

    # The first one of all: lets the check's box in, on the check page only, whoever writes the Content-Security-Policy.
    class PolicyMiddleware
      NAMES = %w[content-security-policy content-security-policy-report-only].freeze

      def initialize(app) = @app = app

      def call(env)
        status, headers, body = @app.call(env)
        if env[ASKING]
          headers = headers.to_h do |name, value|
            next [name, value] unless NAMES.include?(name.downcase)

            [name, value.is_a?(Array) ? value.map { |one| OnRails.checker.csp(one) } : OnRails.checker.csp(value)]
          end
        end
        [status, headers, body]
      end
    end
  end
end
