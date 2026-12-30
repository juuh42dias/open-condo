require "test_helper"

class PackagesControllerTest < ActionDispatch::IntegrationTest
  test "staff logging a package notifies the unit resident and owners" do
    sign_in users(:admin)

    assert_difference -> { users(:resident).notifications.where(category: "package").count }, 1 do
      assert_difference -> { users(:manager).notifications.where(category: "package").count }, 1 do
        post packages_path, params: {
          package: {
            unit_id: units(:one).id,
            recipient_name: "Resident User",
            carrier: "UPS",
            sender: "Bookstore",
            tracking_code: "PKG-1001"
          }
        }
      end
    end

    package = Package.last
    assert_redirected_to package_path(package)
    assert_equal "notified", package.status
    assert package.notified_at.present?
    assert_equal 0, users(:admin).notifications.where(category: "package").count

    notification = users(:resident).notifications.where(category: "package").last
    assert_equal package_path(package), notification.link
    assert_includes notification.body, "Resident User"
  end

  test "notify_pickup still notifies recipients for legacy received packages" do
    package = Package.create!(unit: units(:one), recipient_name: "Resident User", status: "received")
    sign_in users(:admin)

    assert_difference -> { users(:resident).notifications.where(category: "package").count }, 1 do
      patch notify_pickup_package_path(package)
    end

    assert_redirected_to package_path(package)
    assert_equal "notified", package.reload.status
  end

  test "logging a package for a unit without contacts still succeeds" do
    empty_unit = Unit.create!(building: buildings(:one), unit_number: "998", unit_type: "apartment",
                              bedrooms: 1, bathrooms: 1, area: 40, status: "available")
    sign_in users(:admin)

    assert_no_difference -> { Notification.where(category: "package").count } do
      post packages_path, params: {
        package: { unit_id: empty_unit.id, recipient_name: "Unknown Recipient", carrier: "DHL" }
      }
    end

    assert_redirected_to package_path(Package.last)
    assert_equal "notified", Package.last.status
  end
end
