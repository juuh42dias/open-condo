class BoardPostsController < ApplicationController
  before_action :set_post, only: %i[show edit update destroy toggle_pin]
  before_action :authorize_post_access!, only: %i[show]
  before_action :authorize_post_management!, only: %i[edit update destroy]
  before_action :require_staff!, only: %i[toggle_pin]

  def index
    base = visible_posts
    base = base.where(category: params[:category]) if params[:category].present?

    if params[:q].present?
      query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
      base = base.where("title ILIKE :q OR body ILIKE :q", q: query)
    end

    @posts = base.ordered.includes(:building, :user).limit(60)
  end

  def show
    @comments = @post.board_comments.ordered.includes(:user)
    @comment = BoardComment.new
  end

  def new
    @post = BoardPost.new(category: "discussion", building_id: current_user.units.pick(:building_id))
    @buildings = available_buildings
  end

  def create
    @post = current_user.board_posts.new(post_params)

    unless available_buildings.exists?(id: @post.building_id)
      @buildings = available_buildings
      @post.errors.add(:building, :not_available)
      return render :new, status: :unprocessable_entity
    end

    if @post.save
      redirect_to @post, notice: t("flash.board_posts.published")
    else
      @buildings = available_buildings
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @buildings = available_buildings
  end

  def update
    @buildings = available_buildings

    unless available_buildings.exists?(id: post_params[:building_id])
      @post.errors.add(:building, :not_available)
      return render :edit, status: :unprocessable_entity
    end

    if @post.update(post_params)
      redirect_to @post, notice: t("flash.board_posts.updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @post.destroy
    redirect_to board_posts_path, notice: t("flash.board_posts.deleted"), status: :see_other
  end

  def toggle_pin
    @post.update!(pinned: !@post.pinned?)
    redirect_to @post, notice: @post.pinned? ? t("flash.board_posts.pinned") : t("flash.board_posts.unpinned"), status: :see_other
  end

  private

  def visible_posts
    return BoardPost.all if staff_user?

    BoardPost.for_buildings(current_user.units.select(:building_id))
  end

  def available_buildings
    return Building.ordered if staff_user?

    Building.where(id: current_user.units.select(:building_id)).ordered
  end

  def set_post
    @post = BoardPost.find(params[:id])
  end

  def authorize_post_access!
    return if staff_user? || current_user.units.exists?(building_id: @post.building_id)

    redirect_to board_posts_path, alert: t("flash.board_posts.unauthorized_view")
  end

  def authorize_post_management!
    return if @post.editable_by?(current_user)

    redirect_to @post, alert: t("flash.board_posts.unauthorized_manage")
  end

  def post_params
    permitted = %i[title body category building_id]
    permitted << :pinned if staff_user?
    params.require(:board_post).permit(*permitted)
  end
end
