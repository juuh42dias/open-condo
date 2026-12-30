class MaintenanceRequestsController < ApplicationController
  before_action :set_request, only: %i[show edit update destroy start complete cancel]
  before_action :authorize_request_access!, only: %i[show edit update]
  before_action :require_staff!, only: %i[start complete]
  before_action :require_admin!, only: %i[destroy]

  def index
    @requests = (staff_user? ? MaintenanceRequest.all : MaintenanceRequest.for_user(current_user))
      .by_priority
      .includes(:user, :unit)
  end

  def show
    @comment = MaintenanceComment.new
  end

  def new
    @maintenance_request = MaintenanceRequest.new(priority: "medium", category: "other")
    @units = available_units
  end

  def create
    @maintenance_request = current_user.maintenance_requests.new(request_params)
    @maintenance_request.status ||= "pending"
    assign_requester_for_staff

    unless available_units.exists?(id: @maintenance_request.unit_id)
      @units = available_units
      @maintenance_request.errors.add(:unit, :not_available)
      return render :new, status: :unprocessable_entity
    end

    if @maintenance_request.save
      notify_new_request
      redirect_to @maintenance_request, notice: t("flash.maintenance_requests.submitted")
    else
      @units = available_units
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @units = available_units
    @staff_members = User.staff.ordered
  end

  def update
    previous_status = @maintenance_request.status

    if @maintenance_request.update(request_params)
      if staff_user? && @maintenance_request.user != current_user && (previous_status != @maintenance_request.status || @maintenance_request.saved_change_to_assigned_to_id?)
        Notification.notify_localized(
          user: @maintenance_request.user,
          title_key: "notifications.maintenance.updated_title",
          body_key: "notifications.maintenance.updated_body",
          title: @maintenance_request.title,
          status: @maintenance_request.status_label,
          assignment: @maintenance_request.assignment_label,
          link: maintenance_request_path(@maintenance_request),
          category: "maintenance"
        )
      end
      redirect_to @maintenance_request, notice: t("flash.maintenance_requests.updated")
    else
      @units = available_units
      @staff_members = User.staff.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def start
    @maintenance_request.mark_in_progress!
    notify_request_owner("started_title", "started_body")
    redirect_to @maintenance_request, notice: t("flash.maintenance_requests.in_progress"), status: :see_other
  end

  def complete
    @maintenance_request.mark_completed!
    notify_request_owner("completed_title", "completed_body")
    redirect_to @maintenance_request, notice: t("flash.maintenance_requests.completed"), status: :see_other
  end

  def cancel
    unless staff_user? || @maintenance_request.user == current_user
      return redirect_to root_path, alert: t("flash.unauthorized")
    end

    @maintenance_request.cancel!
    notify_request_owner("cancelled_title", "cancelled_body")
    redirect_to @maintenance_request, notice: t("flash.maintenance_requests.cancelled"), status: :see_other
  end

  def destroy
    @maintenance_request.destroy
    redirect_to maintenance_requests_path, notice: t("flash.maintenance_requests.deleted"), status: :see_other
  end

  private

  def available_units
    units = current_user.units
    units.respond_to?(:ordered) ? units.ordered.includes(:building) : units
  end

  def set_request
    @maintenance_request = MaintenanceRequest.find(params[:id])
  end

  def authorize_request_access!
    return if staff_user? || @maintenance_request.user == current_user

    redirect_to root_path, alert: t("flash.maintenance_requests.unauthorized_view")
  end

  def request_params
    permitted = %i[title description priority category unit_id status]
    permitted -= %i[status] unless staff_user?
    permitted += %i[assigned_to_id vendor_name estimated_cost actual_cost] if staff_user?
    params.require(:maintenance_request).permit(*permitted)
  end

  # When staff files a request for a unit, attribute it to that unit's resident
  # (or owner) so they can follow it and receive status notifications.
  def assign_requester_for_staff
    return unless staff_user?

    unit = Unit.find_by(id: @maintenance_request.unit_id)
    requester = unit&.current_resident&.user || unit&.owners&.first&.user
    @maintenance_request.user = requester if requester
  end

  def notify_new_request
    recipients = User.staff.where.not(id: current_user.id).to_a
    recipients << @maintenance_request.user unless @maintenance_request.user == current_user
    Notification.notify_many_localized(
      recipients.uniq,
      title_key: "notifications.maintenance.new_request_title",
      body_key: "notifications.maintenance.new_request_body",
      title: @maintenance_request.title,
      unit: @maintenance_request.unit.unit_number,
      priority: I18n.t("helpers.priority.#{@maintenance_request.priority}"),
      link: maintenance_request_path(@maintenance_request),
      category: "maintenance"
    )
  end

  def notify_request_owner(title_suffix, body_suffix)
    return if @maintenance_request.user == current_user

    Notification.notify_localized(
      user: @maintenance_request.user,
      title_key: "notifications.maintenance.#{title_suffix}",
      body_key: "notifications.maintenance.#{body_suffix}",
      title: @maintenance_request.title,
      link: maintenance_request_path(@maintenance_request),
      category: "maintenance"
    )
  end
end
