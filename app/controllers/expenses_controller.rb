class ExpensesController < ApplicationController
  before_action :require_staff!
  before_action :set_expense, only: %i[edit update destroy]

  def index
    @expenses = Expense.ordered.includes(:building, :user)
    @expenses = @expenses.where(building_id: params[:building_id]) if params[:building_id].present?
    @expenses = @expenses.where(category: params[:category]) if params[:category].present?
    @expenses = @expenses.where(status: params[:status]) if params[:status].present?

    @total = @expenses.sum(:amount)
    @paid_total = @expenses.paid.sum(:amount)
    @pending_total = @expenses.pending.sum(:amount)
    @buildings = Building.ordered
  end

  def new
    @expense = Expense.new(category: "maintenance", status: "paid", spent_on: Date.current)
    @buildings = Building.ordered
  end

  def create
    @expense = current_user.expenses.new(expense_params)

    if @expense.save
      redirect_to expenses_path, notice: t("flash.expenses.created")
    else
      @buildings = Building.ordered
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @buildings = Building.ordered
  end

  def update
    if @expense.update(expense_params)
      redirect_to expenses_path, notice: t("flash.expenses.updated")
    else
      @buildings = Building.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @expense.destroy
    redirect_to expenses_path, notice: t("flash.expenses.deleted"), status: :see_other
  end

  private

  def set_expense
    @expense = Expense.find(params[:id])
  end

  def expense_params
    params.require(:expense).permit(:building_id, :category, :vendor, :description, :amount, :spent_on, :status, :invoice_number)
  end
end
