class DocumentsController < ApplicationController
  before_action :set_document, only: %i[show edit update destroy]
  before_action :authorize_document_access!, only: %i[show]
  before_action :require_staff!, except: %i[index show]

  def index
    @documents = Document.visible_to(current_user).ordered.includes(:building, :user, file_attachment: :blob)
    @documents = @documents.where(category: params[:category]) if params[:category].present?
    @documents = @documents.where(building_id: params[:building_id]) if params[:building_id].present?

    if params[:q].present?
      query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
      @documents = @documents.where("title ILIKE :q OR description ILIKE :q", q: query)
    end
  end

  def show; end

  def new
    @document = Document.new(category: "other", published_at: Time.current)
  end

  def create
    @document = current_user.documents.new(document_params)

    if @document.save
      notify_audience(document_path(@document))
      redirect_to @document, notice: t("flash.documents.published")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @document.update(document_params)
      redirect_to @document, notice: t("flash.documents.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @document.destroy
    redirect_to documents_path, notice: t("flash.documents.deleted"), status: :see_other
  end

  private

  def set_document
    @document = Document.find(params[:id])
  end

  def authorize_document_access!
    return if @document.accessible_by?(current_user)

    redirect_to documents_path, alert: t("flash.documents.unauthorized_view")
  end

  def document_params
    params.require(:document).permit(:title, :description, :category, :building_id, :published_at, :external_url, :file)
  end

  def notify_audience(link)
    return unless @document.published?

    audience = if @document.building_id.present?
                 User.residents_and_owners_of_building(@document.building_id)
               else
                 User.where(role: %w[owner resident])
               end
    Notification.notify_many_localized(
      audience,
      title_key: "notifications.documents.new_title",
      body_key: "notifications.documents.new_body",
      title: @document.title,
      link: link,
      category: "document"
    )
  end
end
