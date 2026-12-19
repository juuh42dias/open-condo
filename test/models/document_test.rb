require "test_helper"

class DocumentTest < ActiveSupport::TestCase
  def build_document(overrides = {})
    Document.new({
      user: users(:admin), title: "Rules", category: "bylaws",
      published_at: 1.day.ago, external_url: "https://example.com/rules.pdf"
    }.merge(overrides))
  end

  test "requires file or external link" do
    doc = build_document(external_url: nil)
    assert_not doc.valid?
    assert_includes doc.errors[:base].join, "Attach a file"

    doc.file.attach(io: StringIO.new("hello"), filename: "rules.txt", content_type: "text/plain")
    assert doc.valid?
  end

  test "validates category and title" do
    assert_not build_document(title: "Hi").valid?
    assert_not build_document(category: "bogus").valid?
  end

  test "accessibility scoped to building and publication" do
    building_one_doc = build_document(building: buildings(:one))
    building_two_doc = build_document(building: buildings(:two))
    community_doc = build_document(building: nil)
    draft = build_document(building: buildings(:one), published_at: 1.day.from_now)

    resident = users(:resident)
    assert building_one_doc.accessible_by?(resident)
    assert community_doc.accessible_by?(resident)
    assert_not building_two_doc.accessible_by?(resident)
    assert_not draft.accessible_by?(resident)
    assert draft.accessible_by?(users(:admin))
  end
end
