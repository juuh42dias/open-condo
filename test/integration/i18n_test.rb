require "test_helper"

class I18nTest < ActionDispatch::IntegrationTest
  def flatten_keys(hash, prefix = nil, out = [])
    hash.each do |key, value|
      full = prefix ? "#{prefix}.#{key}" : key.to_s
      if value.is_a?(Hash)
        flatten_keys(value, full, out)
      else
        out << full
      end
    end
    out
  end

  def locale_keys(locale)
    files = [
      "config/locales/#{locale}.yml",
      "config/locales/#{locale}.views.yml",
      "config/locales/devise.#{locale}.yml"
    ]
    keys = []
    files.each do |path|
      data = YAML.load_file(Rails.root.join(path), aliases: true) || {}
      keys.concat(flatten_keys(data[locale] || {}))
    end
    keys.uniq
  end

  test "all three locales have the same translation keys" do
    en = locale_keys("en-US")
    pt = locale_keys("pt-BR")
    es = locale_keys("es")

    assert_empty en - pt, "pt-BR is missing keys: #{(en - pt).sort.first(20).join(', ')}"
    assert_empty en - es, "es is missing keys: #{(en - es).sort.first(20).join(', ')}"
    assert_empty pt - en, "en-US is missing keys: #{(pt - en).sort.first(20).join(', ')}"
    assert_empty es - en, "en-US is missing keys: #{(es - en).sort.first(20).join(', ')}"
  end

  test "enum values have translations in every locale" do
    enum_values = {
      "user" => { "role" => User::ROLES },
      "unit" => { "unit_type" => Unit::UNIT_TYPES, "status" => Unit::STATUSES },
      "maintenance_request" => {
        "category" => MaintenanceRequest::CATEGORIES,
        "priority" => MaintenanceRequest::PRIORITIES,
        "status" => MaintenanceRequest::STATUSES
      },
      "notice" => { "priority" => Notice::PRIORITIES },
      "payment" => { "payment_type" => Payment::PAYMENT_TYPES, "status" => Payment::STATUSES },
      "reservation" => { "status" => Reservation::STATUSES },
      "visitor" => { "status" => %w[departed on_site approved expected pending] },
      "package" => { "status" => Package::STATUSES },
      "violation" => {
        "violation_type" => Violation::VIOLATION_TYPES,
        "severity" => Violation::SEVERITIES,
        "status" => Violation::STATUSES
      },
      "poll" => { "status" => Poll::STATUSES },
      "document" => { "category" => Document::CATEGORIES },
      "event" => { "category" => Event::CATEGORIES },
      "event_rsvp" => { "status" => EventRsvp::STATUSES },
      "board_post" => { "category" => BoardPost::CATEGORIES },
      "vehicle" => { "vehicle_type" => Vehicle::TYPES, "permit_status" => Vehicle::PERMIT_STATUSES },
      "expense" => { "category" => Expense::CATEGORIES, "status" => Expense::STATUSES }
    }

    %w[en-US pt-BR es].each do |locale|
      enum_values.each do |model, attrs|
        attrs.each do |attribute, values|
          values.each do |value|
            key = "enums.#{model}.#{attribute}.#{value}"
            assert I18n.exists?(key, :"#{locale}"), "Missing #{locale} translation for #{key}"
          end
        end
      end
      Notification::CATEGORIES.each do |category|
        assert I18n.exists?("enums.notification.category.#{category}", :"#{locale}"), "Missing notification category #{category} in #{locale}"
      end
    end
  end

  test "signed out login page detects browser language from Accept-Language" do
    get new_user_session_path, headers: { "Accept-Language" => "pt-BR,pt;q=0.9,en;q=0.8" }
    assert_response :success
    assert_match "Bem-vindo de volta", response.body
    assert_select "html[lang='pt-BR']"
    assert_select "form.locale-form", count: 3

    get new_user_session_path, headers: { "Accept-Language" => "es-MX,es;q=0.9" }
    assert_response :success
    assert_match "Bienvenido de nuevo", response.body
    assert_select "html[lang='es']"

    get new_user_session_path
    assert_response :success
    assert_match "Welcome back", response.body
  end

  test "switching locale stores choice in session and user profile" do
    patch set_locale_path("pt-BR"), params: { redirect_to: "/users/sign_in" }
    assert_redirected_to "/users/sign_in"
    assert_equal "Idioma atualizado.", flash[:notice]

    follow_redirect!
    assert_response :success
    assert_match "Bem-vindo de volta", response.body

    sign_in users(:resident)
    patch set_locale_path("es"), params: { redirect_to: dashboard_path }
    assert_redirected_to dashboard_path
    assert_equal "es", users(:resident).reload.locale

    follow_redirect!
    assert_response :success
    assert_match "Hola,", response.body
    assert_select "html[lang='es']"
  end

  test "switching locale removes an old locale query parameter from the redirect" do
    patch set_locale_path("es"), params: { redirect_to: "/dashboard?locale=pt-BR&filter=open" }
    assert_redirected_to "/dashboard?filter=open"

    patch set_locale_path("es"), params: { redirect_to: "https://evil.example/phish" }
    assert_redirected_to root_path
  end

  test "invalid locale is rejected without changing the session" do
    patch set_locale_path("xx-YY")
    assert_response :redirect
    assert_equal "Invalid language.", flash[:alert]
  end

  test "signed in user's saved locale preference is used automatically" do
    user = users(:resident)
    user.update!(locale: "pt-BR")
    sign_in user

    get dashboard_path
    assert_response :success
    assert_match "Olá,", response.body
    assert_match "Veja o que está acontecendo na sua comunidade", response.body
    assert_match "Solicitações abertas", response.body
    assert_select "html[lang='pt-BR']"
  end

  test "validation messages and enum labels are localized" do
    I18n.with_locale(:"pt-BR") do
      user = User.new
      user.valid?
      assert_includes user.errors.full_messages.join, "não pode ficar em branco"
      assert_equal "Encanamento", MaintenanceRequest.new(category: "plumbing").category_label
      assert_equal "Administrador", User.new(role: "admin").role_label
      assert_equal "Em andamento", MaintenanceRequest.new(status: "in_progress").status_label
    end

    I18n.with_locale(:es) do
      user = User.new
      user.valid?
      assert_includes user.errors.full_messages.join, "no puede estar en blanco"
      assert_equal "Plomería", MaintenanceRequest.new(category: "plumbing").category_label
      assert_equal "Gerente", User.new(role: "manager").role_label
    end
  end

  test "CSV exports use the current locale" do
    Expense.create!(building: buildings(:one), user: users(:admin), category: "utilities",
                    description: "Energia", amount: 120, spent_on: Date.current, status: "paid")
    admin = users(:admin)
    admin.update!(locale: "pt-BR")
    sign_in admin

    get export_reports_path(type: "expenses")
    assert_response :success
    assert_includes response.media_type, "text/csv"
    assert_match "Edifício", response.body
    assert_match "Categoria", response.body
    assert_match "Energia", response.body
  end

  test "offline page includes translations for all supported languages" do
    get "/offline.html"
    assert_response :success
    body = response.body.dup.force_encoding("UTF-8")
    assert_match "You're offline", body
    assert_match "Você está offline", body
    assert_match "Estás sin conexión", body
  end

  test "notifications are created in the recipient's language" do
    recipient = users(:resident)
    recipient.update!(locale: "pt-BR")

    notification = Notification.notify_localized(
      user: recipient,
      title_key: "notifications.documents.new_title",
      body_key: "notifications.documents.new_body",
      title: "Regulamento",
      link: "/documents/1",
      category: "document"
    )

    assert_equal "Novo documento: Regulamento", notification.title
    assert_equal "Publicado na biblioteca de documentos.", notification.body
  end

  test "main screens render in pt-BR and es for residents and staff" do
    document = Document.create!(user: users(:admin), building: buildings(:one), title: "Doc i18n",
                                category: "bylaws", published_at: 1.day.ago, external_url: "https://example.com/doc.pdf")
    event = Event.create!(user: users(:admin), building: buildings(:one), title: "Evento i18n",
                          category: "social", location: "Salão", starts_at: 2.days.from_now,
                          ends_at: 2.days.from_now + 1.hour, description: "Evento de teste.")
    post = BoardPost.create!(user: users(:admin), building: buildings(:one), title: "Post i18n",
                             body: "Publicação de teste.", category: "discussion")
    vehicle = Vehicle.create!(unit: units(:one), user: users(:resident), make: "Honda", model: "Civic",
                              color: "Azul", license_plate: "I18-001", vehicle_type: "car")

    %w[pt-BR es].each do |locale|
      users(:resident).update!(locale: locale)
      sign_in users(:resident)
      [
        dashboard_path, notifications_path, buildings_path, building_path(buildings(:one)),
        common_areas_path, common_area_path(common_areas(:one)), notices_path, notice_path(notices(:one)),
        events_path, event_path(event), board_posts_path, board_post_path(post),
        maintenance_requests_path, maintenance_request_path(maintenance_requests(:one)),
        new_maintenance_request_path, reservations_path, visitors_path, visitors_path,
        packages_path, vehicles_path, vehicle_path(vehicle), new_vehicle_path,
        violations_path, new_violation_path, polls_path, documents_path, document_path(document),
        payments_path, payment_path(payments(:one))
      ].each do |path|
        get path
        assert_response :success, "Expected #{path} to render for resident in #{locale}"
      end

      sign_out users(:resident)
      users(:admin).update!(locale: locale)
      sign_in users(:admin)
      [
        dashboard_path, new_event_path, edit_event_path(event), edit_board_post_path(post),
        new_document_path, edit_document_path(document), new_expense_path, expenses_path,
        reports_path, reports_path(building_id: buildings(:one).id), users_path,
        new_user_path, edit_user_path(users(:resident)), new_vehicle_path, edit_vehicle_path(vehicle),
        edit_maintenance_request_path(maintenance_requests(:one)), new_poll_path, new_notice_path
      ].each do |path|
        get path
        assert_response :success, "Expected #{path} to render for staff in #{locale}"
      end
      sign_out users(:admin)
    end
  end
end
