require "test_helper"

class CommonAreasControllerTest < ActionDispatch::IntegrationTest
  test "resident can list common areas" do
    sign_in users(:resident)
    get common_areas_path
    assert_response :success
  end

  test "resident can view a common area" do
    sign_in users(:resident)
    get common_area_path(common_areas(:one))
    assert_response :success
  end
end
