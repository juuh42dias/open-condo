require "test_helper"

class BoardPostTest < ActiveSupport::TestCase
  test "validates content and category" do
    post = BoardPost.new(user: users(:resident), building: buildings(:one), title: "Hi", body: "short", category: "bogus")
    assert_not post.valid?
    post.title = "Recommended plumber"
    post.body = "Very reliable and fair pricing."
    post.category = "recommendation"
    assert post.valid?
  end

  test "comments update counter cache and permissions" do
    post = BoardPost.create!(user: users(:resident), building: buildings(:one), title: "Bike for sale",
                             body: "Lightly used city bike, great condition.", category: "for_sale")
    assert post.editable_by?(users(:resident))
    assert_not post.editable_by?(users(:owner))
    assert post.editable_by?(users(:manager))

    comment = post.board_comments.create!(user: users(:owner), body: "Is it still available?")
    assert_equal 1, post.reload.board_comments_count
    assert comment.deletable_by?(users(:owner))
    assert comment.deletable_by?(users(:admin))
    assert_not comment.deletable_by?(users(:resident))
  end

  test "ordered puts pinned posts first" do
    older = BoardPost.create!(user: users(:resident), building: buildings(:one), title: "Normal post",
                              body: "Some regular message here.", category: "discussion", created_at: 1.day.ago)
    pinned = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Pinned post",
                               body: "Important announcement here.", category: "discussion", pinned: true)
    assert_equal [pinned, older], BoardPost.ordered.to_a.first(2)
  end
end
