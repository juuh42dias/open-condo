# Per-request attributes (Rails 8 ActiveSupport::CurrentAttributes pattern).
class Current < ActiveSupport::CurrentAttributes
  attribute :user
end
