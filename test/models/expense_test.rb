require "test_helper"

class ExpenseTest < ActiveSupport::TestCase
  def build_expense(overrides = {})
    Expense.new({
      building: buildings(:one), user: users(:admin), category: "utilities",
      description: "Water bill", amount: 150.50, spent_on: Date.current, status: "paid"
    }.merge(overrides))
  end

  test "validates amount and category" do
    assert build_expense.valid?
    assert_not build_expense(amount: 0).valid?
    assert_not build_expense(description: "x").valid?
    assert_not build_expense(category: "bogus").valid?
  end

  test "scopes and monthly totals" do
    paid = build_expense(description: "Paid expense", status: "paid", amount: 100, spent_on: Date.current.beginning_of_month).tap(&:save!)
    pending = build_expense(description: "Pending expense", status: "pending", amount: 50, spent_on: Date.current.beginning_of_month).tap(&:save!)

    assert_includes Expense.paid, paid
    assert_not_includes Expense.paid, pending
    assert_equal 100, Expense.paid.sum(:amount)
    assert_equal 100, Expense.paid.monthly_totals[Date.current.strftime("%Y-%m")].to_f
    assert_equal 150, Expense.monthly_totals[Date.current.strftime("%Y-%m")].to_f
  end
end
