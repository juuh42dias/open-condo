class MaintenanceCommentsController < ApplicationController
  before_action :set_request
  before_action :authorize_request_access!
  before_action :set_comment, only: %i[destroy]

  def create
    @comment = @maintenance_request.maintenance_comments.new(comment_params)
    @comment.user = current_user
    @comment.internal = false unless staff_user?

    if @comment.save
      notify_participants
      redirect_to @maintenance_request, notice: "Update posted."
    else
      redirect_to @maintenance_request, alert: @comment.errors.full_messages.to_sentence
    end
  end

  def destroy
    unless @comment.deletable_by?(current_user)
      return redirect_to @maintenance_request, alert: "You can only delete your own comments."
    end

    @comment.destroy
    redirect_to @maintenance_request, notice: "Comment deleted.", status: :see_other
  end

  private

  def set_request
    @maintenance_request = MaintenanceRequest.find(params[:maintenance_request_id])
  end

  def authorize_request_access!
    return if staff_user? || @maintenance_request.user == current_user

    redirect_to root_path, alert: "You are not authorized to view this request."
  end

  def set_comment
    @comment = @maintenance_request.maintenance_comments.find(params[:id])
  end

  def comment_params
    permitted = %i[body]
    permitted << :internal if staff_user?
    params.require(:maintenance_comment).permit(*permitted)
  end

  def notify_participants
    return if @comment.internal?

    if @maintenance_request.user != current_user
      Notification.notify(
        user: @maintenance_request.user,
        title: "New update on #{@maintenance_request.title}",
        body: "#{current_user.name}: #{@comment.body.truncate(140)}",
        link: maintenance_request_path(@maintenance_request),
        category: "maintenance"
      )
    end

    assigned = @maintenance_request.assigned_to
    return unless assigned.present? && assigned != current_user && assigned != @maintenance_request.user

    Notification.notify(
      user: assigned,
      title: "New comment on #{@maintenance_request.title}",
      body: "#{current_user.name}: #{@comment.body.truncate(140)}",
      link: maintenance_request_path(@maintenance_request),
      category: "maintenance"
    )
  end
end
