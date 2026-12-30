# The "Are you human?" page for the visitors who look like scrapers.
# Every setting: https://github.com/JDODER260/scraper-check-ruby#settings

Rails.application.config.scraper_check.tap do |config|
  # Two free keys from https://www.cloudflare.com/products/turnstile/. Without them nobody is asked anything.
  config.site_key = ENV["SCRAPER_CHECK_SITE_KEY"] || Rails.application.credentials.dig(:scraper_check, :site_key)
  config.secret_key = ENV["SCRAPER_CHECK_SECRET_KEY"] || Rails.application.credentials.dig(:scraper_check, :secret_key)

  # The live site downloads the address lists by itself, now and every week. The first time takes a minute or two.
  # Set it to false if you run bin/rails scraper_check:update_lists every week yourself.
  config.auto_update = Rails.env.production?

  # true = count who would be asked, and ask nobody. A good way to start.
  config.only_watch = false

  # Beginnings of addresses that programs are meant to use. They are never asked.
  config.exempt_paths = ["/api/", "/webhooks/"]

  # For who can't do the check: an email address, a phone number, or a page like "/contact".
  config.contact = ""

  # Who is signed in is never asked. Devise is known by itself. With the sign-in that comes with Rails 8:
  # config.signed_in = ->(request) { (id = request.cookie_jar.signed[:session_id]) && Session.exists?(id: id) }
end
