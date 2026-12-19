class BoardCommentsController < ApplicationController
  before_action :set_post
  before_action :authorize_post_access!
  before_action :set_comment, only: %i[destroy]

  def create
    @comment = @post.board_comments.new(comment_params)
    @comment.user = current_user

    if @comment.save
      notify_post_author
      redirect_to @post, notice: "Comment added."
    else
      redirect_to @post, alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    unless @comment.deletable_by?(current_user)
      return redirect_to @post, alert: "You can only delete your own comments."
    end

    @comment.destroy
    redirect_to @post, notice: "Comment deleted.", status: :see_other
  end

  private

  def set_post
    @post = BoardPost.find(params[:board_post_id])
  end

  def set_comment
    @comment = @post.board_comments.find(params[:id])
  end

  def authorize_post_access!
    return if staff_user? || current_user.units.exists?(building_id: @post.building_id)

    redirect_to board_posts_path, alert: "You are not authorized to view this post."
  end

  def comment_params
    params.require(:board_comment).permit(:body)
  end

  def notify_post_author
    return if @post.user == current_user

    Notification.notify(
      user: @post.user,
      title: "#{current_user.name} commented on #{@post.title}",
      body: @comment.body.truncate(140),
      link: board_post_path(@post),
      category: "board"
    )
  end
end
