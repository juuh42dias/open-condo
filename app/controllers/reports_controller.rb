require "csv"

class ReportsController < ApplicationController
  before_action :require_staff!

  def index
    @buildings = Building.ordered
    @selected_building = Building.find_by(id: params[:building_id]) if params[:building_id].present?

    payments = filtered_payments
    expenses = filtered_expenses
    units = filtered_units
    requests = filtered_requests

    cache_key = [
      "reports/summary/v1",
      @selected_building&.id || "all",
      payments.maximum(:updated_at)&.to_i, payments.count,
      expenses.maximum(:updated_at)&.to_i, expenses.count,
      units.maximum(:updated_at)&.to_i, units.count,
      requests.maximum(:updated_at)&.to_i, requests.count
    ]

    @summary = Rails.cache.fetch(cache_key, expires_in: 5.minutes) do
      income = payments.paid.sum(:amount)
      expense_total = expenses.paid.sum(:amount)
      total_units = units.count
      occupied_units = units.where(status: "occupied").count
      {
        financial: Payment.financial_summary(payments),
        income_total: income,
        pending_total: payments.where(status: %w[pending overdue]).sum(:amount),
        overdue_total: payments.overdue.sum(:amount),
        expenses_total: expense_total,
        expenses_pending_total: expenses.pending.sum(:amount),
        net_income: income - expense_total,
        units_total: total_units,
        occupied_units: occupied_units,
        occupancy_rate: total_units.zero? ? 0 : ((occupied_units.to_f / total_units) * 100).round,
        open_requests: requests.open_requests.count,
        completed_requests: requests.completed.count,
        pending_visitors: Visitor.pending_approval.count,
        open_violations: Violation.open_cases.count
      }
    end

    @months = build_monthly_series(payments, expenses)
    @payments_by_type = payments.group(:payment_type).sum(:amount)
    @expenses_by_category = expenses.paid.group(:category).sum(:amount)
    @requests_by_category = requests.group(:category).count
  end

  def export
    type = params[:type].to_s
    building_id = params[:building_id].presence
    csv = case type
          when "payments" then export_payments(building_id)
          when "expenses" then export_expenses(building_id)
          when "units" then export_units(building_id)
          when "maintenance" then export_maintenance(building_id)
          else
            return redirect_to reports_path, alert: "Unknown report type."
          end

    send_data csv, filename: "opencondo-#{type}-#{Date.current}.csv", type: "text/csv; charset=utf-8"
  end

  private

  def filtered_payments
    payments = Payment.all
    if @selected_building
      payments = payments.where(unit_id: Unit.where(building_id: @selected_building.id).select(:id))
    end
    payments
  end

  def filtered_expenses
    expenses = Expense.all
    expenses = expenses.where(building_id: @selected_building.id) if @selected_building
    expenses
  end

  def filtered_units
    units = Unit.all
    units = units.where(building_id: @selected_building.id) if @selected_building
    units
  end

  def filtered_requests
    requests = MaintenanceRequest.all
    if @selected_building
      requests = requests.where(unit_id: Unit.where(building_id: @selected_building.id).select(:id))
    end
    requests
  end

  def build_monthly_series(payments, expenses)
    income = payments.paid
      .where("COALESCE(paid_at, created_at) >= ?", 5.months.ago.beginning_of_month)
      .group(Arel.sql("TO_CHAR(COALESCE(paid_at, created_at), 'YYYY-MM')"))
      .sum(:amount)
    spending = expenses.paid
      .where("spent_on >= ?", 5.months.ago.to_date.beginning_of_month)
      .group(Arel.sql("TO_CHAR(spent_on, 'YYYY-MM')"))
      .sum(:amount)

    5.downto(0).map do |ago|
      month = ago.months.ago
      key = month.strftime("%Y-%m")
      { label: month.strftime("%b %Y"), key: key, income: income[key] || 0, expenses: spending[key] || 0 }
    end
  end

  def scoped_payments(building_id)
    relation = Payment.ordered.includes(:user, unit: :building)
    relation = relation.where(unit_id: Unit.where(building_id: building_id).select(:id)) if building_id.present?
    relation
  end

  def scoped_expenses(building_id)
    relation = Expense.ordered.includes(:building, :user)
    relation = relation.where(building_id: building_id) if building_id.present?
    relation
  end

  def scoped_units(building_id)
    relation = Unit.ordered.includes(:building, :residents, :owners)
    relation = relation.where(building_id: building_id) if building_id.present?
    relation
  end

  def scoped_requests(building_id)
    relation = MaintenanceRequest.ordered.includes(:user, :unit, :assigned_to)
    relation = relation.where(unit_id: Unit.where(building_id: building_id).select(:id)) if building_id.present?
    relation
  end

  def export_payments(building_id)
    CSV.generate(headers: true) do |csv|
      csv << ["ID", "Building", "Unit", "Billed to", "Type", "Description", "Amount", "Due date", "Status", "Paid at"]
      scoped_payments(building_id).find_each do |payment|
        csv << [payment.id, payment.building&.name, payment.unit&.unit_number, payment.user&.name,
                payment.payment_type_label, payment.description, payment.amount.to_f, payment.due_date,
                payment.status_label, payment.paid_at&.iso8601]
      end
    end
  end

  def export_expenses(building_id)
    CSV.generate(headers: true) do |csv|
      csv << ["ID", "Building", "Category", "Vendor", "Description", "Amount", "Spent on", "Status", "Invoice", "Recorded by"]
      scoped_expenses(building_id).find_each do |expense|
        csv << [expense.id, expense.building&.name, expense.category_label, expense.vendor, expense.description,
                expense.amount.to_f, expense.spent_on, expense.status_label, expense.invoice_number, expense.user&.name]
      end
    end
  end

  def export_units(building_id)
    CSV.generate(headers: true) do |csv|
      csv << ["ID", "Building", "Unit", "Type", "Bedrooms", "Bathrooms", "Area", "Status", "Current resident", "Owners"]
      scoped_units(building_id).find_each do |unit|
        csv << [unit.id, unit.building&.name, unit.unit_number, unit.unit_type_label, unit.bedrooms,
                unit.bathrooms, unit.area.to_f, unit.status, unit.current_resident&.user&.name,
                unit.owners.map { |owner| owner.user&.name }.compact.join("; ")]
      end
    end
  end

  def export_maintenance(building_id)
    CSV.generate(headers: true) do |csv|
      csv << ["ID", "Building", "Unit", "Title", "Category", "Priority", "Status", "Reported by", "Assigned to", "Vendor", "Estimated cost", "Actual cost", "Created at", "Completed at"]
      scoped_requests(building_id).find_each do |request|
        csv << [request.id, request.building&.name, request.unit&.unit_number, request.title, request.category_label,
                request.priority, request.status_label, request.user&.name, request.assigned_to&.name,
                request.vendor_name, request.estimated_cost&.to_f, request.actual_cost&.to_f,
                request.created_at&.iso8601, request.completed_at&.iso8601]
      end
    end
  end
end
