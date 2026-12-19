require "test_helper"

class MaintenanceCommentTest < ActiveSupport::TestCase
  test "hides internal notes from residents" do
    request = maintenance_requests(:one)
    public_note = MaintenanceComment.create!(maintenance_request: request, user: users(:admin), body: "Plumber scheduled.")
    internal_note = MaintenanceComment.create!(maintenance_request: request, user: users(:admin), body: "Secret staff note.", internal: true)

    resident_notes = request.comments_for(users(:resident))
    staff_notes = request.comments_for(users(:admin))

    assert_includes resident_notes, public_note
    assert_not_includes resident_notes, internal_note
    assert_includes staff_notes, internal_note
  end

  test "validates body" do
    comment = MaintenanceComment.new(maintenance_request: maintenance_requests(:one), user: users(:resident), body: "")
    assert_not comment.valid?
  end
end
