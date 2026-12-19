module EventsHelper
  # Minimal RFC 5545 iCalendar output so residents can subscribe/add events
  # to Apple Calendar, Google Calendar or Outlook.
  def events_ics(events)
    [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//OpenCondo//Events//EN",
      "CALSCALE:GREGORIAN",
      "METHOD:PUBLISH",
      "X-WR-CALNAME:OpenCondo Events",
      *events.map { |event| ics_event_lines(event) },
      "END:VCALENDAR"
    ].flatten.join("\r\n")
  end

  def event_ics(event)
    events_ics([event])
  end

  private

  def ics_event_lines(event)
    lines = [
      "BEGIN:VEVENT",
      "UID:event-#{event.id}@opencondo",
      "DTSTAMP:#{Time.current.utc.strftime('%Y%m%dT%H%M%SZ')}",
      "DTSTART:#{event.starts_at.utc.strftime('%Y%m%dT%H%M%SZ')}"
    ]
    lines << "DTEND:#{event.ends_at.utc.strftime('%Y%m%dT%H%M%SZ')}" if event.ends_at.present?
    lines << "SUMMARY:#{ics_escape(event.title)}"
    lines << "LOCATION:#{ics_escape(event.location)}" if event.location.present?
    description = [event.description, event.building&.name].compact_blank.join("\n\n")
    lines << "DESCRIPTION:#{ics_escape(description)}" if description.present?
    lines << "END:VEVENT"
    lines
  end

  def ics_escape(text)
    text.to_s
      .gsub("\\", "\\\\\\\\")
      .gsub("\r\n", "\n")
      .gsub("\n", "\\n")
      .gsub(",", "\\,")
      .gsub(";", "\\;")
  end
end
