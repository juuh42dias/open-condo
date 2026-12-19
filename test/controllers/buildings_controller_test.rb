require "test_helper"

class BuildingsControllerTest < ActionDispatch::IntegrationTest
  test "resident can list and view buildings" do
    sign_in users(:resident)
    get buildings_path
    assert_response :success
    get building_path(buildings(:one))
    assert_response :success
  end
end
