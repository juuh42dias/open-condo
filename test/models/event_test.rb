require "test_helper"

class EventTest < ActiveSupport::TestCase
  def build_event(overrides = {})
    Event.new({
      building: buildings(:one), user: users(:admin), title: "Pool party",
      category: "social", starts_at: 2.days.from_now, ends_at: 3.days.from_now, capacity: 2
    }.merge(overrides))
  end

  test "validates times and capacity" do
    assert build_event.valid?
    assert_not build_event(ends_at: 1.day.from_now).valid?
    assert_not build_event(capacity: 0).valid?
    assert_not build_event(category: "bogus").valid?
  end

  test "rsvp counts, capacity and uniqueness" do
    event = build_event
    event.save!

    rsvp = event.event_rsvps.create!(user: users(:resident), status: "going")
    assert_equal 1, event.going_count
    assert_not event.full?

    event.event_rsvps.create!(user: users(:owner), status: "maybe")
    assert_equal 1, event.maybe_count

    dup = event.event_rsvps.new(user: users(:resident), status: "going")
    assert_not dup.valid?

    event.event_rsvps.create!(user: users(:manager), status: "going")
    assert event.reload.full?

    overflow = event.event_rsvps.new(user: users(:admin), status: "going")
    assert_not overflow.valid?
    assert_includes overflow.errors.full_messages.join, "capacity"
  end

  test "upcoming and past scopes" do
    upcoming = build_event(title: "Future event").tap(&:save!)
    past = build_event(title: "Past event", starts_at: 2.days.ago, ends_at: 1.day.ago).tap(&:save!)

    assert_includes Event.upcoming, upcoming
    assert_not_includes Event.upcoming, past
    assert_includes Event.past, past
  end
end
