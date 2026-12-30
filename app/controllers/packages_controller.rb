class PackagesController < ApplicationController
  before_action :set_package, only: %i[show notify_pickup mark_picked_up mark_returned destroy]
  before_action :require_staff!, only: %i[new create notify_pickup mark_picked_up mark_returned destroy]
  before_action :authorize_package_access!, only: %i[show]

  def index
    base = staff_user? ? Package.all : Package.for_units(current_user.units.select(:id))
    @packages = base.ordered.includes(unit: :building)
    @awaiting_count = base.awaiting_pickup.count
  end

  def show; end

  def new
    @package = Package.new(status: "received")
    @units = Unit.ordered.includes(:building)
  end

  def create
    @package = Package.new(package_params)

    if @package.save
      @package.notify!
      notify_recipients
      redirect_to @package, notice: t("flash.packages.logged")
    else
      @units = Unit.ordered.includes(:building)
      render :new, status: :unprocessable_entity
    end
  end

  def notify_pickup
    @package.notify!
    notify_recipients
    redirect_to @package, notice: t("flash.packages.notified"), status: :see_other
  end

  def mark_picked_up
    @package.mark_picked_up!
    redirect_to @package, notice: t("flash.packages.picked_up"), status: :see_other
  end

  def mark_returned
    @package.mark_returned!
    redirect_to @package, notice: t("flash.packages.returned"), status: :see_other
  end

  def destroy
    @package.destroy
    redirect_to packages_path, notice: t("flash.packages.removed"), status: :see_other
  end

  private

  def set_package
    @package = Package.find(params[:id])
  end

  def authorize_package_access!
    return if staff_user? || current_user.units.exists?(id: @package.unit_id)

    redirect_to root_path, alert: t("flash.packages.unauthorized_view")
  end

  def package_params
    params.require(:package).permit(:unit_id, :recipient_name, :sender, :carrier, :tracking_code, :notes)
  end

  def notify_recipients
    Notification.notify_many_localized(
      package_recipients,
      title_key: "notifications.packages.ready_title",
      body_key: "notifications.packages.ready_body",
      carrier: @package.carrier.presence || I18n.t("common.parcel"),
      recipient: @package.recipient_name,
      unit: @package.unit.unit_number,
      link: package_path(@package),
      category: "package"
    )
  end

  def package_recipients
    users = [@package.unit.current_resident&.user]
    users.concat(@package.unit.owners.map(&:user))
    users.compact.uniq
  end
end
