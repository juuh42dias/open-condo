require "test_helper"

class BoardPostsControllerTest < ActionDispatch::IntegrationTest
  test "resident creates a post in their own building" do
    sign_in users(:resident)
    assert_difference("BoardPost.count", 1) do
      post board_posts_path, params: {
        board_post: { title: "Plumber recommendation", body: "Can anyone recommend a good plumber?",
                      category: "recommendation", building_id: buildings(:one).id }
      }
    end
    post_record = BoardPost.last
    assert_redirected_to board_post_path(post_record)
    assert_equal users(:resident), post_record.user
  end

  test "resident cannot post to another building" do
    sign_in users(:resident)
    assert_no_difference("BoardPost.count") do
      post board_posts_path, params: {
        board_post: { title: "Wrong building", body: "This should not be allowed at all.",
                      category: "discussion", building_id: buildings(:two).id }
      }
    end
    assert_response :unprocessable_entity
  end

  test "resident sees only their building's posts" do
    own = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Our post",
                            body: "Relevant to building one residents.", category: "discussion")
    other = BoardPost.create!(user: users(:admin), building: buildings(:two), title: "Other post",
                              body: "Relevant to building two residents.", category: "discussion")

    sign_in users(:resident)
    get board_posts_path
    assert_response :success
    assert_match own.title, response.body
    assert_no_match other.title, response.body

    get board_post_path(other)
    assert_redirected_to board_posts_path
  end

  test "comments notify the post author and can be deleted by owner" do
    post_record = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Quiet hours",
                                    body: "Reminder about quiet hours after 10pm.", category: "discussion")
    sign_in users(:resident)

    assert_difference("BoardComment.count", 1) do
      assert_difference -> { users(:admin).notifications.where(category: "board").count }, 1 do
        post board_post_board_comments_path(post_record), params: { board_comment: { body: "Thanks for the reminder!" } }
      end
    end
    comment = BoardComment.last
    assert_redirected_to board_post_path(post_record)

    delete board_post_board_comment_path(post_record, comment)
    assert_redirected_to board_post_path(post_record)
    assert_not BoardComment.exists?(comment.id)
  end

  test "users cannot edit other people's posts but staff can moderate" do
    post_record = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Moderated post",
                                    body: "Original body text.", category: "discussion")

    sign_in users(:resident)
    get edit_board_post_path(post_record)
    assert_redirected_to board_post_path(post_record)

    sign_in users(:manager)
    patch toggle_pin_board_post_path(post_record)
    assert_redirected_to board_post_path(post_record)
    assert post_record.reload.pinned?

    delete board_post_path(post_record)
    assert_not BoardPost.exists?(post_record.id)
  end
end
