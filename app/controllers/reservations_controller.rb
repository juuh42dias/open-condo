class ReservationsController < ApplicationController
  before_action :set_reservation, only: %i[show confirm cancel destroy]
  before_action :authorize_staff!, only: %i[confirm]
  before_action :authorize_reservation_access!, only: %i[show cancel destroy]

  def index
    @reservations = scope_for_index.ordered.includes(:user, common_area: :building)
  end

  def show; end

  def new
    @building = Building.find(params[:building_id])
    @common_area = @building.common_areas.find(params[:common_area_id])
    @reservation = @common_area.reservations.new(start_time: 1.day.from_now.change(hour: 10), end_time: 1.day.from_now.change(hour: 12))
  end

  def create
    @building = Building.find(params[:building_id])
    @common_area = @building.common_areas.find(params[:common_area_id])
    @reservation = @common_area.reservations.new(reservation_params)
    @reservation.user = current_user
    @reservation.status = "pending"

    if @reservation.save
      Notification.notify_many_localized(
        User.staff.where.not(id: current_user.id),
        title_key: "notifications.reservations.new_request_title",
        body_key: "notifications.reservations.new_request_body",
        area: @reservation.common_area.name,
        when: @reservation.time_range_label,
        link: reservation_path(@reservation),
        category: "reservation"
      )
      redirect_to @reservation, notice: t("flash.reservations.requested")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def confirm
    @reservation.confirm!
    notify_booker("confirmed_title", "confirmed_body")
    redirect_to @reservation, notice: t("flash.reservations.confirmed"), status: :see_other
  end

  def cancel
    @reservation.cancel!
    notify_booker("cancelled_title", "cancelled_body")
    redirect_to @reservation, notice: t("flash.reservations.cancelled"), status: :see_other
  end

  def destroy
    @reservation.destroy
    redirect_to reservations_path, notice: t("flash.reservations.removed"), status: :see_other
  end

  private

  def scope_for_index
    staff_user? ? Reservation.all : Reservation.for_user(current_user)
  end

  def set_reservation
    @reservation = Reservation.find(params[:id])
  end

  def authorize_staff!
    return if staff_user?

    redirect_to root_path, alert: t("flash.unauthorized")
  end

  def authorize_reservation_access!
    return if staff_user? || @reservation.user == current_user

    redirect_to root_path, alert: t("flash.reservations.unauthorized_view")
  end

  def reservation_params
    params.require(:reservation).permit(:start_time, :end_time)
  end

  def notify_booker(title_suffix, body_suffix)
    return if @reservation.user == current_user

    Notification.notify_localized(
      user: @reservation.user,
      title_key: "notifications.reservations.#{title_suffix}",
      body_key: "notifications.reservations.#{body_suffix}",
      area: @reservation.common_area.name,
      when: @reservation.time_range_label,
      link: reservation_path(@reservation),
      category: "reservation"
    )
  end
end
