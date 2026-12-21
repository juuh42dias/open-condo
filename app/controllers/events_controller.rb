class EventsController < ApplicationController
  before_action :set_event, only: %i[show edit update destroy rsvp]
  before_action :authorize_event_access!, only: %i[show rsvp]
  before_action :require_staff!, only: %i[new create edit update destroy]

  def index
    base = visible_events
    base = base.where(category: params[:category]) if params[:category].present?
    if params[:q].present?
      query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)}%"
      base = base.where("title ILIKE :q OR description ILIKE :q OR location ILIKE :q", q: query)
    end
    @upcoming_events = base.upcoming.includes(:building, :user, :event_rsvps)
    @past_events = base.past.includes(:building, :user, :event_rsvps).limit(12)

    respond_to do |format|
      format.html
      format.ics do
        send_data helpers.events_ics(base.upcoming.includes(:building, :user)),
                  type: "text/calendar; charset=utf-8",
                  filename: "opencondo-events.ics",
                  disposition: "inline"
      end
    end
  end

  def show
    @rsvp = @event.rsvp_for(current_user)
    @going = @event.event_rsvps.where(status: "going").includes(:user).map(&:user)

    respond_to do |format|
      format.html
      format.ics do
        send_data helpers.event_ics(@event),
                  type: "text/calendar; charset=utf-8",
                  filename: "event-#{@event.id}.ics",
                  disposition: "inline"
      end
    end
  end

  def new
    @event = Event.new(category: "community", starts_at: 1.day.from_now.change(hour: 18, min: 0), ends_at: 1.day.from_now.change(hour: 20, min: 0))
    @buildings = Building.ordered
  end

  def create
    @event = current_user.events.new(event_params)

    if @event.save
      Notification.notify_many_localized(
        User.residents_and_owners_of_building(@event.building_id),
        title_key: "notifications.events.new_title",
        body_key: "notifications.events.new_body",
        title: @event.title,
        when: @event.when_label,
        link: event_path(@event),
        category: "event"
      )
      redirect_to @event, notice: t("flash.events.published")
    else
      @buildings = Building.ordered
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @buildings = Building.ordered
  end

  def update
    if @event.update(event_params)
      redirect_to @event, notice: t("flash.events.updated")
    else
      @buildings = Building.ordered
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @event.destroy
    redirect_to events_path, notice: t("flash.events.deleted"), status: :see_other
  end

  def rsvp
    status = params[:status].to_s

    unless EventRsvp::STATUSES.include?(status)
      return redirect_to @event, alert: t("flash.events.invalid_rsvp")
    end

    rsvp = @event.rsvp_for(current_user)
    if rsvp
      rsvp.update!(status: status) unless rsvp.status == status
    else
      rsvp = @event.event_rsvps.create!(user: current_user, status: status)
    end

    notify_organizer(rsvp)
    redirect_to @event, notice: t("flash.events.rsvp_saved"), status: :see_other
  rescue ActiveRecord::RecordInvalid => e
    redirect_to @event, alert: e.record.errors.full_messages.to_sentence
  end

  private

  def visible_events
    return Event.all if staff_user?

    Event.for_buildings(current_user.units.select(:building_id))
  end

  def set_event
    @event = Event.find(params[:id])
  end

  def authorize_event_access!
    return if staff_user? || current_user.units.exists?(building_id: @event.building_id)

    redirect_to events_path, alert: t("flash.events.unauthorized_view")
  end

  def event_params
    params.require(:event).permit(:title, :description, :location, :starts_at, :ends_at, :capacity, :category, :building_id)
  end

  def notify_organizer(rsvp)
    return if @event.user == current_user || current_user.staff?

    Notification.notify_localized(
      user: @event.user,
      title_key: "notifications.events.rsvp_title",
      body_key: "notifications.events.new_body",
      name: current_user.name,
      status: I18n.t("enums.event_rsvp.status.#{rsvp.status}"),
      title: @event.title,
      when: @event.when_label,
      link: event_path(@event),
      category: "event"
    )
  end
end
