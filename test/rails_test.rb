# frozen_string_literal: true

ENV["RAILS_ENV"] = "production"
require "minitest/autorun"
require "tmpdir"
require "logger"
require "rails"
require "action_controller/railtie"
require "rails-scraper-check"

ROOT = Dir.mktmpdir
Minitest.after_run { FileUtils.rm_rf(ROOT) }
FileUtils.mkdir_p(File.join(ROOT, "config/initializers"))
FileUtils.mkdir_p(File.join(ROOT, "storage/scraper_check"))
FileUtils.cp(File.join(__dir__, "test-lists.bin"), File.join(ROOT, "storage/scraper_check/addresses.bin"))
LOG = StringIO.new

class PagesController < ActionController::Base
  def show = render(plain: "the page")

  def sign_in
    session[:user] = "me"
    render(plain: "hello")
  end
end

# As Devise does it.
class Warden
  User = Struct.new(:user)
  def initialize(app) = @app = app

  def call(env)
    env["warden"] = User.new(ActionDispatch::Request.new(env).session[:user])
    @app.call(env)
  end
end

class Shop < Rails::Application
  config.root = ROOT
  config.eager_load = false
  config.logger = Logger.new(LOG)
  config.secret_key_base = "x" * 64
  config.hosts.clear
  config.load_defaults Rails::VERSION::STRING.to_f
  config.middleware.use Warden
  config.action_dispatch.trusted_proxies = [IPAddr.new("44.0.0.0/8"), IPAddr.new("127.0.0.1")]
  config.scraper_check.site_key = "site-key"
  config.scraper_check.secret_key = "secret-key"
  config.scraper_check.exempt_paths = ["/webhooks/"]
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.script_src :self, "'strict-dynamic'"
  end
  config.content_security_policy_nonce_generator = ->(_request) { "n0nce" }
  config.content_security_policy_nonce_directives = %w[script-src]
  routes.append do
    get "/sign-in", to: "pages#sign_in"
    match "*any", to: "pages#show", via: :all
  end
end
Shop.initialize!
ScraperCheck::OnRails.checker.ask_provider = ->(_url, fields) { {"success" => fields["response"] == "good"} }

class RailsTest < Minitest::Test
  HOME, CLOUD = "8.20.30.40", "3.10.20.30"
  BROWSER = {
    "HTTP_USER_AGENT" => "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36",
    "HTTP_ACCEPT_LANGUAGE" => "en-US,en;q=0.9", "HTTP_SEC_FETCH_MODE" => "navigate", "REMOTE_ADDR" => "127.0.0.1"
  }.freeze

  def ask(path, address = CLOUD, method: "GET", **more)
    env = Rack::MockRequest.env_for("https://shop.example#{path}", method: method, **more.slice(:params))
    status, headers, body = Shop.call(env.merge(BROWSER, "HTTP_X_FORWARDED_FOR" => address, **more.except(:params)))
    text = +""
    body.each { |part| text << part }
    body.close if body.respond_to?(:close)
    [status, headers.to_h.transform_keys(&:downcase), text]
  end

  def cookie(headers) = Array(headers["set-cookie"]).flat_map { |one| one.split("\n") }.map { |one| one.split(";").first }.join("; ")

  def test_who_is_asked
    assert_equal [200, "the page"], ask("/a", HOME).values_at(0, 2)
    status, headers, page = ask("/caf%C3%A9?x=1")
    assert_equal 403, status
    assert_includes page, 'name="next" value="/caf%C3%A9?x=1"'
    assert_includes page, 'nonce="n0nce"'
    assert_includes page, "turbo-visit-control"
    assert_equal page.bytesize.to_s, headers["content-length"]
    assert_match(/script-src 'self' 'strict-dynamic' 'nonce-n0nce' https:\/\/challenges.cloudflare.com; frame-src 'self' https/, headers["content-security-policy"])
    refute_includes ask("/a", HOME)[1]["content-security-policy"], "cloudflare"
    assert_equal ["", 403], ask("/a", method: "HEAD").values_at(2, 0)
    assert_equal 403, ask("/no/such/page.php")[0]
  end

  def test_passing
    status, headers, = ask("/are-you-human/", method: "POST", params: {"cf-turnstile-response" => "good", "next" => "/a"})
    assert_equal [303, "/a"], [status, headers["location"]]
    assert_equal "the page", ask("/a", "HTTP_COOKIE" => cookie(headers))[2]
    assert_equal 403, ask("/are-you-human/", method: "POST", params: {"cf-turnstile-response" => "bad"})[0]
  end

  def test_never_asked
    status, headers, = ask("/sign-in", HOME)
    assert_equal 200, status, LOG.string
    signed_in = cookie(headers)
    assert_equal "the page", ask("/a", "HTTP_COOKIE" => signed_in)[2]
    %w[/webhooks/x /up /rails/active_storage/blobs/x /cable].each { |path| assert_equal 200, ask(path)[0], path }
    assert_equal 422, ask("/form", method: "PUT")[0] # Rails' own check of forms has it
  end

  def test_whose_address
    assert_equal 200, ask("/a", "#{CLOUD}, #{HOME}")[0]
    assert_equal 200, ask("/a", "#{HOME}, 44.1.2.3")[0] # a proxy Rails was told of
    assert_equal 403, ask("/a", HOME, "REMOTE_ADDR" => CLOUD)[0]
  end

  def test_counting_in_a_cache
    store = ScraperCheck::OnRails::CacheStore.new(ActiveSupport::Cache::MemoryStore.new)
    assert_equal [true, false, "1"], [store.add("a", "1", 60), store.add("a", "2", 60), store.get("a")]
    assert_equal [1, 2, "2"], [store.incr("n", 60), store.incr("n", 60), store.get("n")]
    store.set("a", "3", 60)
    store.delete("n")
    assert_equal ["3", nil], [store.get("a"), store.get("n")]
    down = ScraperCheck::OnRails::CacheStore.new(ActiveSupport::Cache::NullStore.new)
    assert_raises(IOError) { down.incr("n", 60) }
  end

  def test_the_commands
    Shop.load_tasks
    said = lambda do |name, *given|
      out, = capture_io { assert_raises(SystemExit) { Rake::Task["scraper_check:#{name}"].execute(Rake::TaskArguments.new(Rake::Task["scraper_check:#{name}"].arg_names, given)) } }
      out
    end
    Rake::Task["scraper_check:checker"].invoke
    assert_includes said["explain", CLOUD], "yes: Rented server"
    assert_includes said["kept_about", "8.20.1.1"], "Nothing is kept"
    assert_includes said["report"], "Address lists:"
  end

  def test_the_generator
    require "rails/generators"
    require "generators/scraper_check/install_generator"
    capture_io { ScraperCheck::InstallGenerator.start([], destination_root: ROOT) }
    file = File.join(ROOT, "config/initializers/scraper_check.rb")
    before = Shop.config.scraper_check
    Shop.config.scraper_check = ActiveSupport::OrderedOptions.new
    load file
    ScraperCheck::OnRails.make(Shop.config)
    Shop.config.scraper_check.what = 1
    assert_raises(ScraperCheck::SettingsError) { ScraperCheck::OnRails.make(Shop.config) }
  ensure
    Shop.config.scraper_check = before
  end

  def test_nothing_of_ours_failed = refute_includes(LOG.string, "scraper-check failed")
end
