require "test_helper"

class SmokeTest < ActionDispatch::IntegrationTest
  setup do
    @document = Document.create!(user: users(:admin), building: buildings(:one), title: "Smoke doc",
                                 category: "bylaws", published_at: 1.day.ago, external_url: "https://example.com/doc.pdf")
    @event = Event.create!(user: users(:admin), building: buildings(:one), title: "Smoke event",
                           category: "social", location: "Lounge", starts_at: 2.days.from_now,
                           ends_at: 2.days.from_now + 1.hour, description: "A smoke test event.")
    @post = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Smoke post",
                              body: "A smoke test board post.", category: "discussion")
    @vehicle = Vehicle.create!(unit: units(:one), user: users(:resident), make: "Honda", model: "Civic",
                               color: "Blue", license_plate: "SMK-001", vehicle_type: "car")
    @expense = Expense.create!(building: buildings(:one), user: users(:admin), category: "utilities",
                               description: "Smoke expense", amount: 10, spent_on: Date.current, status: "paid")
    @notification = Notification.create!(user: users(:resident), title: "Smoke notification")
  end

  test "resident can render every main screen" do
    sign_in users(:resident)

    paths = [
      dashboard_path, notifications_path, buildings_path, building_path(buildings(:one)),
      common_areas_path, common_area_path(common_areas(:one)),
      notices_path, notice_path(notices(:one)),
      events_path, event_path(@event),
      board_posts_path, board_post_path(@post), new_board_post_path,
      maintenance_requests_path, maintenance_request_path(maintenance_requests(:one)),
      new_maintenance_request_path, edit_maintenance_request_path(maintenance_requests(:one)),
      reservations_path, reservation_path(reservations(:one)),
      visitors_path, visitor_path(visitors(:one)), new_visitor_path,
      packages_path,
      vehicles_path, vehicle_path(@vehicle), new_vehicle_path, edit_vehicle_path(@vehicle),
      violations_path, new_violation_path,
      polls_path, poll_path(Poll.create!(building: buildings(:one), user: users(:admin), title: "Smoke poll",
                                         poll_options_attributes: [{ text: "Yes" }, { text: "No" }])),
      documents_path, document_path(@document),
      payments_path, payment_path(payments(:one)),
      building_unit_path(buildings(:one), units(:one))
    ]

    paths.each do |path|
      get path
      assert_response :success, "Expected #{path} to render for resident"
    end
  end

  test "staff can render management screens" do
    sign_in users(:admin)

    paths = [
      dashboard_path, events_path, new_event_path, edit_event_path(@event),
      board_posts_path, board_post_path(@post), edit_board_post_path(@post),
      vehicles_path, vehicle_path(@vehicle), new_vehicle_path, edit_vehicle_path(@vehicle),
      expenses_path, new_expense_path, edit_expense_path(@expense),
      reports_path, reports_path(building_id: buildings(:one).id),
      new_event_path, edit_maintenance_request_path(maintenance_requests(:one)),
      new_document_path, edit_document_path(@document), document_path(@document),
      new_notice_path, edit_notice_path(notices(:one)),
      users_path, user_path(users(:resident)), new_user_path, edit_user_path(users(:resident)),
      new_payment_path, new_package_path, new_visitor_path,
      new_building_path, edit_building_path(buildings(:one)),
      new_building_unit_path(buildings(:one)), edit_building_unit_path(buildings(:one), units(:one)),
      new_building_common_area_path(buildings(:one)), edit_building_common_area_path(buildings(:one), common_areas(:one)),
      new_violation_path, new_poll_path, edit_poll_path(Poll.create!(building: buildings(:one), user: users(:admin),
                                                                     title: "Editable poll",
                                                                     poll_options_attributes: [{ text: "Yes" }, { text: "No" }]))
    ]

    paths.each do |path|
      get path
      assert_response :success, "Expected #{path} to render for staff"
    end
  end

  test "signed out user can render login page" do
    get new_user_session_path
    assert_response :success
    assert_match "Welcome back", response.body
  end
end
