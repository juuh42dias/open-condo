require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  test "resident sees published accessible documents only" do
    own = Document.create!(user: users(:admin), building: buildings(:one), title: "Building one rules",
                           category: "bylaws", published_at: 1.day.ago, external_url: "https://example.com/one.pdf")
    community = Document.create!(user: users(:admin), building: nil, title: "Community guide",
                                 category: "guides", published_at: 1.day.ago, external_url: "https://example.com/guide.pdf")
    other_building = Document.create!(user: users(:admin), building: buildings(:two), title: "Other building doc",
                                      category: "other", published_at: 1.day.ago, external_url: "https://example.com/two.pdf")
    draft = Document.create!(user: users(:admin), building: buildings(:one), title: "Draft doc",
                             category: "other", published_at: 2.days.from_now, external_url: "https://example.com/draft.pdf")

    sign_in users(:resident)
    get documents_path
    assert_response :success
    assert_match own.title, response.body
    assert_match community.title, response.body
    assert_no_match other_building.title, response.body
    assert_no_match draft.title, response.body

    get document_path(own)
    assert_response :success

    get document_path(other_building)
    assert_redirected_to documents_path
    assert_equal "You are not authorized to view this document.", flash[:alert]

    get document_path(draft)
    assert_redirected_to documents_path
  end

  test "staff can publish a document with an uploaded file" do
    sign_in users(:admin)
    assert_difference("Document.count", 1) do
      post documents_path, params: {
        document: {
          title: "Uploaded bylaws", category: "bylaws", building_id: buildings(:one).id,
          published_at: Time.current, description: "Official copy",
          file: fixture_file_upload("bylaws.txt", "text/plain")
        }
      }
    end
    document = Document.last
    assert_redirected_to document_path(document)
    assert document.file.attached?
    assert_equal 1, users(:resident).notifications.where(category: "document").count
  end

  test "staff can update and delete a document" do
    doc = Document.create!(user: users(:admin), title: "Old title", category: "other",
                           published_at: 1.day.ago, external_url: "https://example.com/old.pdf")

    sign_in users(:admin)
    patch document_path(doc), params: { document: { title: "New title" } }
    assert_redirected_to document_path(doc)
    assert_equal "New title", doc.reload.title

    assert_difference("Document.count", -1) do
      delete document_path(doc)
    end
    assert_redirected_to documents_path
  end

  test "resident cannot create documents" do
    sign_in users(:resident)
    get new_document_path
    assert_redirected_to root_path
  end
end
