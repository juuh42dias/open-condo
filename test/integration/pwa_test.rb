require "test_helper"

class PwaTest < ActionDispatch::IntegrationTest
  test "manifest is valid installable web app manifest" do
    get "/manifest.json"
    assert_response :success

    manifest = JSON.parse(response.body)
    assert_equal "OpenCondo", manifest["short_name"]
    assert_equal "/", manifest["scope"]
    assert_equal "standalone", manifest["display"]
    assert manifest["start_url"].present?
    assert_equal "#0f766e", manifest["theme_color"]

    sizes = manifest["icons"].map { |icon| icon["sizes"] }
    assert_includes sizes, "192x192"
    assert_includes sizes, "512x512"
    assert manifest["icons"].any? { |icon| icon["purpose"] == "maskable" }
    assert manifest["shortcuts"].any?

    manifest["icons"].each do |icon|
      path = Rails.root.join("public", icon["src"].delete_prefix("/"))
      assert File.exist?(path), "Expected icon #{path} to exist"
      assert File.size(path).positive?, "Expected icon #{path} to be non-empty"
    end
  end

  test "service worker, offline page and icons are served" do
    get "/service-worker.js"
    assert_response :success
    assert_match "fetch", response.body
    assert_match "offline.html", response.body
    assert_match "push", response.body
    assert_match "notificationclick", response.body

    get "/offline.html"
    assert_response :success
    assert_match "You're offline", response.body

    get "/icons/icon-192.png"
    assert_response :success
  end

  test "layout wires up PWA metadata and controllers" do
    get new_user_session_path
    assert_response :success
    assert_select 'link[rel="manifest"][href="/manifest.json"]'
    assert_select 'meta[name="theme-color"]'
    assert_select 'meta[name="apple-mobile-web-app-capable"]'
    assert_select 'body[data-controller*="pwa"]'
    assert_select 'body[data-controller*="notifications"]', count: 0
    assert_select '[data-pwa-target="offlineBanner"]'
  end

  test "signed in layout includes notification bell, install action and live stream" do
    sign_in users(:resident)
    get dashboard_path
    assert_response :success
    assert_select 'body[data-controller*="notifications"]'
    assert_select "turbo-cable-stream-source", count: 1
    assert_select '[data-pwa-target="install"]', minimum: 1
    assert_select 'a[href="/notifications"]'
  end
end
