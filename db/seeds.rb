# Idempotent seeds: safe to re-run (`kamal app exec "bin/rails db:seed"`).
# Records are found by their natural keys before creation.

def seed_user!(email, attrs)
  user = User.find_by(email: email)
  return user if user

  User.create!(attrs.merge(email: email)).tap do |u|
    puts "Created user: #{u.email}"
  end
end

admin_user = seed_user!("admin@condo.com",
  name: "Admin User", password: "password", password_confirmation: "password",
  role: "admin", phone: "1234567890")

owner_user = seed_user!("owner@condo.com",
  name: "John Owner", password: "password", password_confirmation: "password",
  role: "owner", phone: "9876543210")

resident_user = seed_user!("resident@condo.com",
  name: "Jane Resident", password: "password", password_confirmation: "password",
  role: "resident", phone: "5555555555")

building = Building.find_or_create_by!(name: "Sunset Towers") do |b|
  b.address = "123 Main St, City, State 12345"
  b.description = "A beautiful condominium complex with amazing amenities"
  b.total_units = 50
end
puts "Building: #{building.name}"

5.times do |i|
  Unit.find_or_create_by!(unit_number: "#{100 + i}", building: building) do |unit|
    unit.unit_type = "apartment"
    unit.bedrooms = 2
    unit.bathrooms = 2
    unit.area = 120.5
    unit.status = "available"
  end
end
puts "Units: #{building.units.count}"

owner = Owner.find_or_create_by!(user: owner_user)
puts "Owner: #{owner_user.name}"

first_unit = building.units.order(:unit_number).first
Ownership.find_or_create_by!(owner: owner, unit: first_unit) do |o|
  o.ownership_percentage = 100.0
end
puts "Ownership for unit #{first_unit.unit_number}"

Resident.find_or_create_by!(user: resident_user, unit: first_unit) do |r|
  r.move_in_date = Date.today
end
puts "Resident: #{resident_user.name}"

first_unit.update!(status: "occupied") unless first_unit.status == "occupied"

[
  { name: "Swimming Pool", description: "Olympic-size swimming pool with lounge area", capacity: 30, hourly_rate: 25.0 },
  { name: "BBQ Area", description: "Outdoor barbecue area with seating", capacity: 20, hourly_rate: 15.0 },
  { name: "Gym", description: "Fully equipped fitness center", capacity: 15, hourly_rate: 10.0 }
].each do |area_data|
  CommonArea.find_or_create_by!(name: area_data[:name], building: building) do |area|
    area.assign_attributes(area_data.except(:name))
  end
end
puts "Common areas: #{building.common_areas.count}"

MaintenanceRequest.where(
  user: resident_user, unit: first_unit, title: "Leaky faucet in kitchen"
).first_or_create! do |mr|
  mr.description = "The kitchen faucet is dripping and needs to be repaired as soon as possible."
  mr.priority = "medium"
  mr.status = "pending"
end

Notice.where(
  building: building, title: "Building Maintenance Notice"
).first_or_create! do |notice|
  notice.user = admin_user
  notice.content = "Please be advised that elevator maintenance will be conducted this weekend. Service may be interrupted."
  notice.priority = "high"
  notice.published_at = Time.current
  notice.expires_at = 1.week.from_now
end

# Balanced Starter Pack samples (best-practice modules)
Package.where(unit: first_unit, tracking_code: "BR123456789").first_or_create! do |package|
  package.recipient_name = resident_user.name
  package.sender = "Amazon"
  package.carrier = "Correios"
  package.notes = "Left in locker A1"
end

Violation.where(unit: first_unit, title: "Noise after quiet hours").first_or_create! do |violation|
  violation.reported_by = admin_user
  violation.description = "Loud music reported after 10pm on two consecutive nights."
  violation.violation_type = "noise"
  violation.severity = "medium"
  violation.fine_amount = 50.0
end

Poll.where(building: building, title: "Should we renovate the playground?").first_or_create! do |poll|
  poll.user = admin_user
  poll.description = "Vote on the 2026 playground renovation proposal."
  poll.closes_at = 2.weeks.from_now
  poll.poll_options_attributes = [{ text: "Yes, renovate" }, { text: "No, keep as is" }, { text: "Needs more info" }]
end

# Document library (files or external links)
[
  {
    title: "Building Bylaws & Rules", category: "bylaws",
    description: "The complete bylaws, house rules and quiet hours for Sunset Towers.",
    external_url: "https://example.com/opencondo/bylaws.pdf", published_at: 1.week.ago
  },
  {
    title: "2026 Annual Budget Summary", category: "financials",
    description: "Approved operating budget and reserve fund contributions for 2026.",
    external_url: "https://example.com/opencondo/2026-budget.pdf", published_at: 2.days.ago
  }
].each do |attrs|
  Document.where(building: building, title: attrs[:title]).first_or_create! do |doc|
    doc.user = admin_user
    doc.category = attrs[:category]
    doc.description = attrs[:description]
    doc.external_url = attrs[:external_url]
    doc.published_at = attrs[:published_at]
  end
end

# Community events + sample RSVP
summer_event = Event.where(building: building, title: "Rooftop Summer Mixer").first_or_create! do |event|
  event.user = admin_user
  event.category = "social"
  event.location = "Rooftop lounge"
  event.starts_at = 10.days.from_now.change(hour: 18, min: 0)
  event.ends_at = 10.days.from_now.change(hour: 21, min: 0)
  event.capacity = 40
  event.description = "Meet your neighbours over drinks and light bites. Bring a friend — RSVP so we can plan refreshments."
end
EventRsvp.where(event: summer_event, user: resident_user).first_or_create!(status: "going")

# Community board posts + comment
welcome_post = BoardPost.where(building: building, title: "Welcome to the community board!").first_or_create! do |post|
  post.user = admin_user
  post.category = "discussion"
  post.pinned = true
  post.body = "Use this space to ask questions, recommend local services, sell or give away items and report lost & found objects."
end
BoardComment.where(board_post: welcome_post, user: resident_user, body: "Thanks for setting this up! Looking forward to connecting with everyone.").first_or_create!

# Parking & vehicle registry
Vehicle.where(license_plate: "ABC1234").first_or_create! do |vehicle|
  vehicle.unit = first_unit
  vehicle.user = resident_user
  vehicle.make = "Toyota"
  vehicle.model = "Corolla"
  vehicle.color = "Silver"
  vehicle.vehicle_type = "car"
  vehicle.parking_spot = "B2-14"
  vehicle.permit_status = "approved"
  vehicle.permit_expires_on = 1.year.from_now.to_date
end

# Operating expenses
[
  { description: "Monthly common area electricity", category: "utilities", vendor: "City Power", amount: 820.00, spent_on: 1.month.ago.to_date, status: "paid", invoice_number: "CP-2041" },
  { description: "Elevator quarterly maintenance", category: "maintenance", vendor: "LiftCare", amount: 450.00, spent_on: 10.days.ago.to_date, status: "pending", invoice_number: "LC-8890" }
].each do |attrs|
  Expense.where(building: building, description: attrs[:description]).first_or_create! do |expense|
    expense.user = admin_user
    expense.category = attrs[:category]
    expense.vendor = attrs[:vendor]
    expense.amount = attrs[:amount]
    expense.spent_on = attrs[:spent_on]
    expense.status = attrs[:status]
    expense.invoice_number = attrs[:invoice_number]
  end
end

# Maintenance conversation sample
leaky_request = MaintenanceRequest.find_by(user: resident_user, unit: first_unit, title: "Leaky faucet in kitchen")
if leaky_request
  MaintenanceComment.where(
    maintenance_request: leaky_request,
    user: admin_user,
    body: "We've scheduled a plumber for Thursday morning between 9am and 12pm."
  ).first_or_create!
end

# Sample notification
Notification.where(user: resident_user, title: "Welcome to OpenCondo").first_or_create! do |notification|
  notification.body = "Install the app on your phone and enable notifications to stay up to date with your community."
  notification.link = "/dashboard"
  notification.category = "general"
end

puts "Seed data ensured successfully!"
