require "test_helper"

class ExpensesControllerTest < ActionDispatch::IntegrationTest
  test "resident cannot access expenses" do
    sign_in users(:resident)
    get expenses_path
    assert_redirected_to root_path

    get new_expense_path
    assert_redirected_to root_path
  end

  test "staff can manage expenses" do
    sign_in users(:admin)
    get expenses_path
    assert_response :success

    assert_difference("Expense.count", 1) do
      post expenses_path, params: {
        expense: { building_id: buildings(:one).id, category: "cleaning", description: "Lobby deep clean",
                   vendor: "Sparkle Co", amount: 320.50, spent_on: Date.current, status: "pending" }
      }
    end
    expense = Expense.last
    assert_redirected_to expenses_path
    assert_equal "pending", expense.status

    get edit_expense_path(expense)
    assert_response :success

    patch expense_path(expense), params: { expense: { status: "paid", description: "Lobby deep clean (paid)" } }
    assert_redirected_to expenses_path
    assert_equal "paid", expense.reload.status

    assert_difference("Expense.count", -1) do
      delete expense_path(expense)
    end
    assert_redirected_to expenses_path
  end

  test "expenses index filters by building and category" do
    Expense.create!(building: buildings(:one), user: users(:admin), category: "utilities",
                    description: "Water", amount: 100, spent_on: Date.current, status: "paid")
    Expense.create!(building: buildings(:two), user: users(:admin), category: "repairs",
                    description: "Roof", amount: 900, spent_on: Date.current, status: "paid")

    sign_in users(:admin)
    get expenses_path(building_id: buildings(:one).id, category: "utilities")
    assert_response :success
    assert_match "Water", response.body
    assert_no_match "Roof", response.body
  end
end
