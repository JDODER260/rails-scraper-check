# frozen_string_literal: true

require_relative "lib/scraper_check/on_rails/version"

Gem::Specification.new do |s|
  s.name = "rails-scraper-check"
  s.version = ScraperCheck::OnRails::VERSION
  s.author = "JDODER260"
  s.summary = "An \"Are you human?\" page for the visitors of your Rails site who look like scrapers and AI crawlers, and only for them."
  s.homepage = "https://github.com/JDODER260/rails-scraper-check"
  s.license = "MIT"
  s.required_ruby_version = ">= 3.2"
  s.files = Dir["lib/**/*", "*.md", "LICENSE"]
  s.metadata = {"changelog_uri" => "#{s.homepage}/blob/main/CHANGELOG.md", "bug_tracker_uri" => "#{s.homepage}/issues"}
  s.add_dependency "railties", ">= 7.1"
  s.add_dependency "actionpack", ">= 7.1"
  s.add_dependency "scraper-check", "~> 0.1"
end
