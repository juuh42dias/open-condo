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

    unless available_units.exists?(id: @maintenance_request.unit_id)
      @units = available_units
      @maintenance_request.errors.add(:unit, "is not available to you")
      return render :new, status: :unprocessable_entity
    end

    if @maintenance_request.save
      Notification.notify_many(
        User.staff.where.not(id: current_user.id),
        title: "New maintenance request: #{@maintenance_request.title}",
        body: "Unit #{@maintenance_request.unit.unit_number} · #{@maintenance_request.priority.titleize} priority",
        link: maintenance_request_path(@maintenance_request),
        category: "maintenance"
      )
      redirect_to @maintenance_request, notice: "Maintenance request submitted."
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
        Notification.notify(
          user: @maintenance_request.user,
          title: "Maintenance request updated: #{@maintenance_request.title}",
          body: "Status: #{@maintenance_request.status_label} · #{@maintenance_request.assignment_label}",
          link: maintenance_request_path(@maintenance_request),
          category: "maintenance"
        )
      end
      redirect_to @maintenance_request, notice: "Maintenance request updated."
    else
      @units = available_units
      @staff_members = User.staff.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def start
    @maintenance_request.mark_in_progress!
    notify_request_owner("Maintenance request started", "Your request is now in progress.")
    redirect_to @maintenance_request, notice: "Request marked as in progress.", status: :see_other
  end

  def complete
    @maintenance_request.mark_completed!
    notify_request_owner("Maintenance request completed", "Your request has been marked complete.")
    redirect_to @maintenance_request, notice: "Request marked as completed.", status: :see_other
  end

  def cancel
    unless staff_user? || @maintenance_request.user == current_user
      return redirect_to root_path, alert: "You are not authorized to perform this action."
    end

    @maintenance_request.cancel!
    notify_request_owner("Maintenance request cancelled", "The request was cancelled.")
    redirect_to @maintenance_request, notice: "Request cancelled.", status: :see_other
  end

  def destroy
    @maintenance_request.destroy
    redirect_to maintenance_requests_path, notice: "Request deleted.", status: :see_other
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

    redirect_to root_path, alert: "You are not authorized to view this request."
  end

  def request_params
    permitted = %i[title description priority category unit_id status]
    permitted -= %i[status] unless staff_user?
    permitted += %i[assigned_to_id vendor_name estimated_cost actual_cost] if staff_user?
    params.require(:maintenance_request).permit(*permitted)
  end

  def notify_request_owner(title, body)
    return if @maintenance_request.user == current_user

    Notification.notify(
      user: @maintenance_request.user,
      title: "#{title}: #{@maintenance_request.title}",
      body: body,
      link: maintenance_request_path(@maintenance_request),
      category: "maintenance"
    )
  end
end
