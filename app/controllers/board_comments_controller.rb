class BoardCommentsController < ApplicationController
  before_action :set_post
  before_action :authorize_post_access!
  before_action :set_comment, only: %i[destroy]

  def create
    @comment = @post.board_comments.new(comment_params)
    @comment.user = current_user

    if @comment.save
      notify_post_author
      redirect_to @post, notice: t("flash.board_comments.created")
    else
      redirect_to @post, alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    unless @comment.deletable_by?(current_user)
      return redirect_to @post, alert: t("flash.board_comments.unauthorized_delete")
    end

    @comment.destroy
    redirect_to @post, notice: t("flash.board_comments.deleted"), status: :see_other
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

    redirect_to board_posts_path, alert: t("flash.board_posts.unauthorized_view")
  end

  def comment_params
    params.require(:board_comment).permit(:body)
  end

  def notify_post_author
    return if @post.user == current_user

    Notification.notify_localized(
      user: @post.user,
      title_key: "notifications.board_comments.reply_title",
      body_key: "notifications.board_comments.reply_body",
      name: current_user.name,
      title: @post.title,
      body: @comment.body.truncate(140),
      link: board_post_path(@post),
      category: "board"
    )
  end
end
