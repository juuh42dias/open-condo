require "test_helper"

class VehiclesControllerTest < ActionDispatch::IntegrationTest
  test "resident registers a vehicle pending approval" do
    sign_in users(:resident)
    assert_difference("Vehicle.count", 1) do
      post vehicles_path, params: {
        vehicle: { unit_id: units(:one).id, make: "Mazda", model: "3", color: "White",
                   license_plate: "new-123", vehicle_type: "car", permit_status: "approved" }
      }
    end
    vehicle = Vehicle.last
    assert_redirected_to vehicle_path(vehicle)
    assert_equal "pending", vehicle.permit_status
    assert_equal "NEW-123", vehicle.license_plate
  end

  test "resident cannot register a vehicle for another building" do
    other_unit = Unit.create!(unit_number: "901", building: buildings(:two), unit_type: "apartment",
                              bedrooms: 1, bathrooms: 1, area: 45, status: "occupied")
    sign_in users(:resident)
    assert_no_difference("Vehicle.count") do
      post vehicles_path, params: {
        vehicle: { unit_id: other_unit.id, make: "Mazda", model: "3", color: "White",
                   license_plate: "BAD-000", vehicle_type: "car" }
      }
    end
    assert_response :unprocessable_entity
  end

  test "staff approve and reject permits with notifications" do
    vehicle = Vehicle.create!(unit: units(:one), user: users(:resident), make: "Honda", model: "Fit",
                              color: "Black", license_plate: "APV-100", vehicle_type: "car")
    sign_in users(:admin)

    assert_difference -> { users(:resident).notifications.where(category: "vehicle").count }, 1 do
      patch approve_vehicle_path(vehicle), params: { parking_spot: "C3" }
    end
    assert_redirected_to vehicle_path(vehicle)
    vehicle.reload
    assert_equal "approved", vehicle.permit_status
    assert_equal "C3", vehicle.parking_spot

    patch reject_vehicle_path(vehicle)
    assert_equal "rejected", vehicle.reload.permit_status
  end

  test "resident cannot approve permits or manage someone else's vehicle" do
    vehicle = Vehicle.create!(unit: units(:one), user: users(:admin), make: "Honda", model: "Fit",
                              color: "Black", license_plate: "ADM-100", vehicle_type: "car")
    sign_in users(:resident)
    patch approve_vehicle_path(vehicle)
    assert_redirected_to root_path
    assert_equal "pending", vehicle.reload.permit_status

    delete vehicle_path(vehicle)
    assert_redirected_to vehicle_path(vehicle)
    assert Vehicle.exists?(vehicle.id)
  end
end
