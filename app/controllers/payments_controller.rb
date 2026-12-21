class PaymentsController < ApplicationController
  before_action :set_payment, only: %i[show mark_paid mark_pending]
  before_action :require_staff!, only: %i[new create mark_paid mark_pending generate_monthly apply_late_fees mark_overdue]
  before_action :authorize_payment_access!, only: %i[show]

  def index
    @payments = (staff_user? ? Payment.all : Payment.where(unit_id: current_user.units.select(:id)))
      .ordered
      .includes(:user, unit: :building)
    @total_pending = @payments.select(&:pending?).sum(&:amount)
    @summary = Payment.financial_summary(staff_user? ? Payment.all : Payment.where(unit_id: current_user.units.select(:id)))
  end

  def show; end

  def new
    @payment = Payment.new(payment_type: "condo_fee", status: "pending", due_date: Date.current.end_of_month)
    @units = Unit.ordered.includes(:building)
  end

  def create
    @payment = Payment.new(payment_params)
    @payment.status ||= "pending"
    unit = Unit.find_by(id: @payment.unit_id)
    @payment.user = payer_for(unit)

    if @payment.user.nil?
      @payment.valid?
      @payment.errors.add(:base, :no_payer)
      @units = Unit.ordered.includes(:building)
      return render :new, status: :unprocessable_entity
    end

    if @payment.save
      if @payment.user != current_user
        Notification.notify_localized(
          user: @payment.user,
          title_key: "notifications.payments.new_charge_title",
          body_key: "notifications.payments.new_charge_body",
          type: @payment.payment_type_label,
          amount: helpers.money(@payment.amount),
          due_date: l(@payment.due_date, format: :short),
          description: @payment.description,
          link: payment_path(@payment),
          category: "payment"
        )
      end
      redirect_to @payment, notice: t("flash.payments.created")
    else
      @units = Unit.ordered.includes(:building)
      render :new, status: :unprocessable_entity
    end
  end

  def mark_paid
    @payment.mark_as_paid!
    notify_billed_user("paid_title", "paid_body")
    redirect_to @payment, notice: t("flash.payments.marked_paid"), status: :see_other
  end

  def mark_pending
    @payment.mark_as_pending!
    notify_billed_user("pending_title", "pending_body")
    redirect_to @payment, notice: t("flash.payments.marked_pending"), status: :see_other
  end

  def generate_monthly
    amount = params[:amount].to_d
    return redirect_to payments_path, alert: t("flash.payments.invalid_amount") if amount <= 0

    created = Payment.generate_monthly_fees!(amount: amount)
    redirect_to payments_path, notice: t("flash.payments.monthly_generated", count: created)
  end

  def mark_overdue
    count = Payment.mark_overdue!
    redirect_to payments_path, notice: t("flash.payments.overdue_marked", count: count), status: :see_other
  end

  def apply_late_fees
    created = Payment.apply_late_fees!(percentage: 2.0)
    redirect_to payments_path, notice: t("flash.payments.late_fees_applied", count: created), status: :see_other
  end

  private

  def payer_for(unit)
    return nil unless unit

    unit.current_resident&.user || unit.owners.first&.user || unit.payments.first&.user
  end

  def set_payment
    @payment = Payment.find(params[:id])
  end

  def authorize_payment_access!
    return if staff_user? || current_user.units.exists?(id: @payment.unit_id)

    redirect_to root_path, alert: t("flash.payments.unauthorized_view")
  end

  def payment_params
    params.require(:payment).permit(:amount, :payment_type, :due_date, :description, :status, :unit_id)
  end

  def notify_billed_user(title_suffix, body_suffix)
    return if @payment.user == current_user

    Notification.notify_localized(
      user: @payment.user,
      title_key: "notifications.payments.#{title_suffix}",
      body_key: "notifications.payments.#{body_suffix}",
      amount: helpers.money(@payment.amount),
      description: @payment.description,
      link: payment_path(@payment),
      category: "payment"
    )
  end
end
