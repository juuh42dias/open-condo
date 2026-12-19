require "test_helper"

class DailyMaintenanceJobTest < ActiveSupport::TestCase
  test "sweeps overdue payments, expires permits, closes polls and prunes read notifications" do
    payment = Payment.create!(user: users(:resident), unit: units(:one), amount: 100, payment_type: "condo_fee",
                              due_date: 3.days.ago.to_date, status: "pending", description: "Overdue test charge")
    vehicle = Vehicle.create!(unit: units(:one), user: users(:resident), make: "Ford", model: "Focus",
                              color: "Red", license_plate: "JOB-123", vehicle_type: "car",
                              permit_status: "approved", permit_expires_on: 1.day.ago.to_date)
    poll = Poll.create!(building: buildings(:one), user: users(:admin), title: "Expired poll?",
                        poll_options_attributes: [{ text: "Yes" }, { text: "No" }],
                        closes_at: 1.day.ago)
    old_notification = Notification.create!(user: users(:resident), title: "Old read notice", read_at: 2.days.ago)
    old_notification.update_column(:created_at, 100.days.ago)

    DailyMaintenanceJob.perform_now

    assert_equal "overdue", payment.reload.status
    assert_equal "expired", vehicle.reload.permit_status
    assert_equal "closed", poll.reload.status
    assert_not Notification.exists?(old_notification.id)
  end
end
