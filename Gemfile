# frozen_string_literal: true

source "https://rubygems.org"

gemspec
# Until it is on RubyGems, and to try both together: the one beside this folder.
gem "actionpack", ENV.fetch("RAILS", ">= 7.1")
core = ENV.fetch("SCRAPER_CHECK_CORE", File.expand_path("../scraper-check-ruby", __dir__))
gem "scraper-check", path: core if File.exist?(core)

gem "json", "< 3" if ENV["RAILS"].to_s.include?("8.0") # Rails 8.0 can't write a session cookie with a newer one
gem "minitest"
gem "railties", ENV.fetch("RAILS", ">= 7.1")
gem "rake"
gem "rubocop", require: false if RUBY_VERSION >= "3.4"
gem "tzinfo-data", platforms: %i[windows jruby]
