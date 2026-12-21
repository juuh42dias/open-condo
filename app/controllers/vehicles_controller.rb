class VehiclesController < ApplicationController
  before_action :set_vehicle, only: %i[show edit update destroy approve reject]
  before_action :authorize_vehicle_access!, only: %i[show]
  before_action :authorize_vehicle_management!, only: %i[edit update destroy]
  before_action :require_staff!, only: %i[approve reject]

  def index
    base = staff_user? ? Vehicle.all : Vehicle.for_units(current_user.units.select(:id))
    @vehicles = base.ordered.includes(:user, unit: :building)
    @pending_count = base.where(permit_status: "pending").count
    @approved_count = base.where(permit_status: "approved").count
  end

  def show; end

  def new
    @vehicle = Vehicle.new(vehicle_type: "car", permit_status: "pending", unit_id: available_units.pick(:id))
    @units = available_units
  end

  def create
    @vehicle = current_user.vehicles.new(vehicle_params)
    @vehicle.permit_status = "pending" unless staff_user?

    unless available_units.exists?(id: @vehicle.unit_id)
      @units = available_units
      @vehicle.errors.add(:unit, :not_available)
      return render :new, status: :unprocessable_entity
    end

    if @vehicle.save
      Notification.notify_many_localized(
        User.staff.where.not(id: current_user.id),
        title_key: "notifications.vehicles.new_request_title",
        body_key: "notifications.vehicles.new_request_body",
        description: @vehicle.description,
        plate: @vehicle.license_plate,
        unit: @vehicle.unit.unit_number,
        link: vehicle_path(@vehicle),
        category: "vehicle"
      )
      redirect_to @vehicle, notice: t("flash.vehicles.registered")
    else
      @units = available_units
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @units = available_units
  end

  def update
    @units = available_units
    attributes = vehicle_params
    attributes = attributes.except(:permit_status) unless staff_user?

    if @vehicle.update(attributes)
      redirect_to @vehicle, notice: t("flash.vehicles.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @vehicle.destroy
    redirect_to vehicles_path, notice: t("flash.vehicles.removed"), status: :see_other
  end

  def approve
    @vehicle.approve!(spot: params[:parking_spot])
    Notification.notify_localized(
      user: @vehicle.user,
      title_key: "notifications.vehicles.approved_title",
      body_key: "notifications.vehicles.approved_body",
      description: @vehicle.description,
      spot: @vehicle.parking_spot.presence || "—",
      link: vehicle_path(@vehicle),
      category: "vehicle"
    )
    redirect_to @vehicle, notice: t("flash.vehicles.approved"), status: :see_other
  end

  def reject
    @vehicle.reject!
    Notification.notify_localized(
      user: @vehicle.user,
      title_key: "notifications.vehicles.rejected_title",
      body_key: "notifications.vehicles.rejected_body",
      description: @vehicle.description,
      plate: @vehicle.license_plate,
      link: vehicle_path(@vehicle),
      category: "vehicle"
    )
    redirect_to @vehicle, notice: t("flash.vehicles.rejected"), status: :see_other
  end

  private

  def available_units
    units = staff_user? ? Unit.all : current_user.units
    units.respond_to?(:ordered) ? units.ordered.includes(:building) : units
  end

  def set_vehicle
    @vehicle = Vehicle.find(params[:id])
  end

  def authorize_vehicle_access!
    return if staff_user? || current_user.units.exists?(id: @vehicle.unit_id)

    redirect_to vehicles_path, alert: t("flash.vehicles.unauthorized_view")
  end

  def authorize_vehicle_management!
    return if staff_user? || @vehicle.user_id == current_user.id

    redirect_to @vehicle, alert: t("flash.vehicles.unauthorized_manage")
  end

  def vehicle_params
    permitted = %i[unit_id make model color license_plate vehicle_type parking_spot notes]
    permitted += %i[permit_status permit_expires_on] if staff_user?
    params.require(:vehicle).permit(*permitted)
  end
end
