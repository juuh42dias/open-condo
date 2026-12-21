# frozen_string_literal: true

class ApplicationController < ActionController::Base
  protect_from_forgery with: :exception

  around_action :switch_locale
  before_action :set_current_user
  before_action :authenticate_user!

  helper_method :staff_user?, :unread_notifications_count

  private

  def switch_locale(&action)
    I18n.with_locale(resolve_locale, &action)
  end

  # Locale priority: explicit param > session choice > user preference > browser > default.
  def resolve_locale
    candidates = [params[:locale], session[:locale]]
    candidates << current_user.locale if user_signed_in?

    candidates.each do |candidate|
      next if candidate.blank?

      locale = normalize_locale(candidate)
      return locale if locale
    end

    locale_from_accept_language || I18n.default_locale
  end

  def normalize_locale(value)
    raw = value.to_s.strip
    return :"pt-BR" if raw.casecmp("pt-BR").zero? || raw.casecmp("pt").zero?
    return :"en-US" if raw.casecmp("en-US").zero? || raw.casecmp("en").zero?
    return :es if raw.casecmp("es").zero?

    I18n.available_locales.find { |locale| locale.to_s.casecmp(raw).zero? }
  end

  def locale_from_accept_language
    request.headers["Accept-Language"].to_s.split(",").each do |entry|
      tag = entry.split(";").first.to_s.strip
      downcased = tag.downcase
      return :"pt-BR" if downcased == "pt" || downcased.start_with?("pt-")
      return :es if downcased == "es" || downcased.start_with?("es-")
      return :"en-US" if downcased == "en" || downcased.start_with?("en-")
    end
    nil
  end

  def set_current_user
    Current.user = current_user
  end

  def staff_user?
    user_signed_in? && current_user.staff?
  end

  def unread_notifications_count
    return 0 unless user_signed_in?

    @unread_notifications_count ||= current_user.notifications.unread.count
  end

  def require_staff!
    return if staff_user?

    redirect_to root_path, alert: t("flash.unauthorized")
  end

  def require_admin!
    return if user_signed_in? && current_user.admin?

    redirect_to root_path, alert: t("flash.admin_required")
  end

  def require_resident_or_owner!
    return if user_signed_in? && (current_user.resident? || current_user.owner?)

    redirect_to root_path, alert: t("flash.residents_only")
  end
end
