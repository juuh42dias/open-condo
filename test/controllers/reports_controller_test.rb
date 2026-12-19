require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  test "resident cannot access reports or exports" do
    sign_in users(:resident)
    get reports_path
    assert_redirected_to root_path
    get export_reports_path(type: "payments")
    assert_redirected_to root_path
  end

  test "staff sees reports and can filter by building" do
    Expense.create!(building: buildings(:one), user: users(:admin), category: "utilities",
                    description: "Electricity", amount: 250, spent_on: Date.current, status: "paid")

    sign_in users(:admin)
    get reports_path
    assert_response :success
    assert_match "Income collected", response.body
    assert_match "Net operating income", response.body

    get reports_path(building_id: buildings(:one).id)
    assert_response :success
    assert_match "Sunset Towers", response.body
  end

  test "staff can export CSV reports" do
    Expense.create!(building: buildings(:one), user: users(:admin), category: "utilities",
                    description: "Electricity", amount: 250, spent_on: Date.current, status: "paid")

    sign_in users(:admin)
    %w[payments expenses units maintenance].each do |type|
      get export_reports_path(type: type)
      assert_response :success
      assert_includes response.media_type, "text/csv"
    end

    get export_reports_path(type: "expenses")
    assert_match "Electricity", response.body
    assert_match "Category", response.body
  end

  test "unknown export type redirects with alert" do
    sign_in users(:admin)
    get export_reports_path(type: "bogus")
    assert_redirected_to reports_path
    assert_equal "Unknown report type.", flash[:alert]
  end
end
