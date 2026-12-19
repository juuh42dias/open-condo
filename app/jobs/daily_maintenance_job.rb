# Recurring housekeeping job scheduled in config/recurring.yml. Runs nightly
# via Solid Queue in production to sweep overdue charges, expire permits and
# prune old read notifications.
class DailyMaintenanceJob < ApplicationJob
  queue_as :default

  def perform
    Payment.mark_overdue!
    Vehicle.where(permit_status: "approved")
      .where("permit_expires_on IS NOT NULL AND permit_expires_on < ?", Date.current)
      .update_all(permit_status: "expired", updated_at: Time.current)
    Notification.read.where("created_at < ?", 90.days.ago).delete_all
    Poll.where(status: "open").where("closes_at IS NOT NULL AND closes_at < ?", Time.current).update_all(status: "closed", updated_at: Time.current)
  end
end
