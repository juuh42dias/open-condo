class DashboardController < ApplicationController
  def index
    @buildings = Building.ordered.to_a
    @units = Unit.ordered.to_a
    @units_by_building = @units.group_by(&:building_id)
    @notices = Notice.active.by_priority.limit(5)
    @open_requests = MaintenanceRequest.open_requests.includes(:unit, :user).by_priority
    @upcoming_reservations = Reservation.upcoming.limit(5)
    @upcoming_events = Event.upcoming.includes(:building).limit(4)

    if staff_user?
      load_staff_dashboard
    else
      load_resident_dashboard
    end
  end

  private

  def load_staff_dashboard
    @pending_visitors = Visitor.pending_approval.ordered.includes(:unit).limit(5)
    @pending_visitors_count = Visitor.pending_approval.count
    @overdue_payments = Payment.overdue.ordered.limit(5)
    @overdue_count = Payment.overdue.count
    @payments_due_total = Payment.where(status: %w[pending overdue]).sum(:amount)
    @maintenance_count = @open_requests.count
    @awaiting_packages = Package.awaiting_pickup.ordered.includes(:unit).limit(5)
    @awaiting_packages_count = Package.awaiting_pickup.count
    @open_violations = Violation.open_cases.ordered.includes(:unit).limit(5)
    @open_violations_count = Violation.open_cases.count
    @active_polls = Poll.open_polls.ordered.limit(5)
    @active_polls_count = Poll.open_polls.count
    @financial_summary = Payment.financial_summary
    @attention_items = build_attention_items
    @attention_total = @maintenance_count + @awaiting_packages_count + @open_violations_count +
                       @pending_visitors_count + @overdue_count
    @brief_items = build_staff_brief
  end

  def load_resident_dashboard
    @my_requests = MaintenanceRequest.for_user(current_user).ordered.limit(5)
    @my_open_requests_count = MaintenanceRequest.for_user(current_user).open_requests.count
    @my_reservations = Reservation.for_user(current_user).upcoming.limit(5)
    @my_payments = Payment.where(unit_id: current_user.units.select(:id)).ordered.limit(5)
    @my_balance = Payment.where(unit_id: current_user.units.select(:id), status: %w[pending overdue]).sum(:amount)
    @my_packages = Package.for_units(current_user.units.select(:id)).awaiting_pickup.ordered.limit(5)
    @my_packages_count = Package.for_units(current_user.units.select(:id)).awaiting_pickup.count
    @my_violations = Violation.for_units(current_user.units.select(:id)).open_cases.ordered.limit(5)
    building_ids = current_user.units.select(:building_id)
    @open_polls = Poll.open_polls.where(building_id: building_ids).ordered.limit(5)
    @upcoming_events = Event.for_buildings(building_ids).upcoming.includes(:building).limit(4)
  end

  # Pendências que o síndico/portaria resolve primeiro: visitantes aguardando
  # aprovação, chamados abertos, encomendas na portaria e infrações.
  def build_attention_items
    items = []

    @pending_visitors.each do |visitor|
      items << attention_item(visitor, "door", visitor_path(visitor), visitor.name, [
        unit_meta(visitor.unit),
        visitor.visit_date ? I18n.l(visitor.visit_date, format: :short) : nil
      ])
    end

    @open_requests.first(4).each do |request|
      items << attention_item(request, "tools", maintenance_request_path(request), request.title, [
        unit_meta(request.unit),
        request.user&.name
      ])
    end

    @awaiting_packages.each do |package|
      items << attention_item(package, "package", package_path(package), package.recipient_name, [
        unit_meta(package.unit),
        package.carrier.presence || I18n.t("dashboard.index.no_carrier")
      ])
    end

    @open_violations.each do |violation|
      items << attention_item(violation, "shield", violation_path(violation), violation.title, [
        unit_meta(violation.unit),
        violation.severity_label
      ])
    end

    items.first(6)
  end

  def attention_item(record, icon_name, path, title, meta_parts)
    { record: record, icon: icon_name, path: path, title: title, meta: meta_parts.compact.join(" · ") }
  end

  def unit_meta(unit)
    return nil if unit.blank?

    I18n.t("dashboard.index.unit_number", number: unit.unit_number)
  end

  def build_staff_brief
    items = []
    items << I18n.t("dashboard.index.brief.requests", count: @maintenance_count) if @maintenance_count.positive?
    items << I18n.t("dashboard.index.brief.parcels", count: @awaiting_packages_count) if @awaiting_packages_count.positive?
    items << I18n.t("dashboard.index.brief.visitors", count: @pending_visitors_count) if @pending_visitors_count.positive?
    items << I18n.t("dashboard.index.brief.overdue", count: @overdue_count) if @overdue_count.positive?
    items << I18n.t("dashboard.index.brief.violations", count: @open_violations_count) if @open_violations_count.positive?
    items << I18n.t("dashboard.index.brief.polls", count: @active_polls_count) if @active_polls_count.positive?
    items
  end
end
