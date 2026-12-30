module DashboardHelper
  # Selos de cada pendência na lista "Precisa de atenção" do painel.
  def dashboard_attention_badges(record)
    case record
    when MaintenanceRequest
      safe_join([ priority_badge(record.priority), status_badge(record) ])
    else
      status_badge(record)
    end
  end
end
