require "test_helper"

class ReservationsControllerTest < ActionDispatch::IntegrationTest
  test "resident lists and views reservations" do
    sign_in users(:resident)
    get reservations_path
    assert_response :success
    get reservation_path(reservations(:one))
    assert_response :success
  end
end
