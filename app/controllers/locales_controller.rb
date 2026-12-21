class LocalesController < ApplicationController
  skip_before_action :authenticate_user!, only: :update

  def update
    locale = I18n.available_locales.find { |available| available.to_s == params[:locale].to_s }

    if locale
      session[:locale] = locale.to_s
      current_user.update!(locale: locale.to_s) if user_signed_in?
      notice = I18n.with_locale(locale) { t("flash.locale_changed") }
      redirect_to safe_redirect_path, notice: notice, status: :see_other
    else
      redirect_back fallback_location: root_path, alert: t("flash.invalid_locale")
    end
  end

  private

  def safe_redirect_path
    path = params[:redirect_to].to_s
    return root_path unless path.start_with?("/") && !path.start_with?("//")

    uri = URI.parse(path)
    return root_path unless uri.host.nil? && uri.scheme.nil?

    query = Rack::Utils.parse_nested_query(uri.query.to_s)
    query.delete("locale")

    clean_path = uri.path.presence || "/"
    clean_path += "?#{query.to_query}" if query.present?
    clean_path += "##{uri.fragment}" if uri.fragment.present?
    clean_path
  rescue URI::InvalidURIError
    root_path
  end
end
