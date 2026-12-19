require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  def create_event(overrides = {})
    Event.create!({
      building: buildings(:one), user: users(:admin), title: "Community yoga",
      category: "fitness", location: "Gym", starts_at: 3.days.from_now, ends_at: 3.days.from_now + 1.hour
    }.merge(overrides))
  end

  test "resident sees only events in their building" do
    own = create_event
    other = create_event(building: buildings(:two), title: "Other building event")

    sign_in users(:resident)
    get events_path
    assert_response :success
    assert_match own.title, response.body
    assert_no_match other.title, response.body

    get event_path(own)
    assert_response :success
    get event_path(other)
    assert_redirected_to events_path
  end

  test "event exports ICS calendar" do
    event = create_event(title: "ICS Test Event")
    sign_in users(:resident)

    get event_path(event, format: :ics)
    assert_response :success
    assert_includes response.media_type, "text/calendar"
    assert_match "BEGIN:VCALENDAR", response.body
    assert_match "SUMMARY:ICS Test Event", response.body

    get events_path(format: :ics)
    assert_response :success
    assert_match "BEGIN:VEVENT", response.body
  end

  test "resident can rsvp and update response" do
    event = create_event
    sign_in users(:resident)

    assert_difference("EventRsvp.count", 1) do
      post rsvp_event_path(event, status: "going")
    end
    assert_redirected_to event_path(event)
    assert_equal "going", event.rsvp_for(users(:resident)).status

    assert_no_difference("EventRsvp.count") do
      post rsvp_event_path(event, status: "maybe")
    end
    assert_equal "maybe", event.rsvp_for(users(:resident)).reload.status

    post rsvp_event_path(event, status: "bogus")
    assert_redirected_to event_path(event)
    assert_equal "Choose a valid RSVP option.", flash[:alert]
  end

  test "capacity prevents overbooking" do
    event = create_event(capacity: 1)
    event.event_rsvps.create!(user: users(:owner), status: "going")

    sign_in users(:resident)
    post rsvp_event_path(event, status: "going")
    assert_redirected_to event_path(event)
    assert_match "at capacity", flash[:alert]
    assert_nil event.rsvp_for(users(:resident))
  end

  test "staff can create update and delete events" do
    sign_in users(:admin)
    assert_difference("Event.count", 1) do
      post events_path, params: {
        event: { title: "Board meeting", category: "meeting", building_id: buildings(:one).id,
                 location: "Lobby", starts_at: 2.days.from_now, ends_at: 2.days.from_now + 2.hours,
                 capacity: 25, description: "Monthly board meeting." }
      }
    end
    event = Event.last
    assert_redirected_to event_path(event)
    assert_equal 1, users(:resident).notifications.where(category: "event").count

    patch event_path(event), params: { event: { title: "Annual board meeting" } }
    assert_redirected_to event_path(event)
    assert_equal "Annual board meeting", event.reload.title

    assert_difference("Event.count", -1) do
      delete event_path(event)
    end
    assert_redirected_to events_path
  end

  test "resident cannot create events" do
    sign_in users(:resident)
    get new_event_path
    assert_redirected_to root_path
  end
end
