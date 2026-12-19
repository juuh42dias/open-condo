require "test_helper"

class UnitsControllerTest < ActionDispatch::IntegrationTest
  test "resident can view a unit" do
    sign_in users(:resident)
    get building_unit_path(buildings(:one), units(:one))
    assert_response :success
  end
end
