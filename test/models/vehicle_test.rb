require "test_helper"

class VehicleTest < ActiveSupport::TestCase
  def build_vehicle(overrides = {})
    Vehicle.new({
      unit: units(:one), user: users(:resident), make: "Honda", model: "Civic",
      color: "Blue", license_plate: " xy-987 ", vehicle_type: "car"
    }.merge(overrides))
  end

  test "normalizes license plate and enforces uniqueness" do
    vehicle = build_vehicle
    assert vehicle.valid?
    vehicle.save!
    assert_equal "XY-987", vehicle.license_plate

    duplicate = build_vehicle(license_plate: "xy-987")
    assert_not duplicate.valid?
    assert_includes duplicate.errors[:license_plate].join, "taken"
  end

  test "approve and reject transitions" do
    vehicle = build_vehicle.tap(&:save!)
    assert vehicle.pending?

    vehicle.approve!(spot: "A1")
    assert vehicle.approved?
    assert_equal "A1", vehicle.parking_spot
    assert_equal 1.year.from_now.to_date, vehicle.permit_expires_on

    vehicle.update!(permit_expires_on: 1.day.ago.to_date)
    assert vehicle.expired?
    assert_equal "Expired", vehicle.status_label

    vehicle.reject!
    assert_equal "rejected", vehicle.permit_status
    assert_not vehicle.approved?
  end

  test "validates required fields and enums" do
    assert_not build_vehicle(make: "").valid?
    assert_not build_vehicle(vehicle_type: "spaceship").valid?
    assert_not build_vehicle(permit_status: "unknown").valid?
  end
end
