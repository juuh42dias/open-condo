class NoticesController < ApplicationController
  before_action :set_notice, only: %i[show edit update destroy]
  before_action :require_staff!, except: %i[index show]

  def index
    @notices = (staff_user? ? Notice.all : Notice.active).by_priority.includes(:building, :user)
  end

  def show; end

  def new
    @notice = Notice.new(priority: "medium", published_at: Time.current)
  end

  def create
    @notice = current_user.notices.new(notice_params)

    if @notice.save
      if @notice.published_at <= Time.current
        notify_building
      else
        NoticePublishedJob.set(wait_until: @notice.published_at).perform_later(@notice.id)
      end
      redirect_to @notice, notice: t("flash.notices.published")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @notice.update(notice_params)
      redirect_to @notice, notice: t("flash.notices.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @notice.destroy
    redirect_to notices_path, notice: t("flash.notices.deleted"), status: :see_other
  end

  private

  def set_notice
    @notice = Notice.find(params[:id])
  end

  def notice_params
    params.require(:notice).permit(:title, :content, :priority, :building_id, :published_at, :expires_at)
  end

  def notify_building
    Notification.notify_many_localized(
      User.residents_and_owners_of_building(@notice.building_id),
      title_key: "notifications.notices.new_title",
      body_key: "notifications.notices.new_body",
      title: @notice.title,
      body: @notice.content.truncate(140),
      link: notice_path(@notice),
      category: "notice"
    )
  end
end
