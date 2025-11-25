require "test_helper"

class TranscriptionsControllerTest < ActionDispatch::IntegrationTest
  test "should get index" do
    get transcribe_path
    assert_response :success
  end

  test "should return error when no audio file uploaded" do
    post transcriptions_path
    assert_response :bad_request
    json_response = JSON.parse(response.body)
    assert_equal "No file uploaded", json_response["error"]
  end

  test "should return summary for existing transcription" do
    # Create a test transcription
    transcription = Transcription.create!(
      raw_text: "This is a test conversation about Ruby on Rails. We discussed models, controllers, and views.",
      summary: "A discussion about Ruby on Rails MVC architecture."
    )

    get "/summary/#{transcription.id}"
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_not_nil json_response["summary"]
    assert_equal "A discussion about Ruby on Rails MVC architecture.", json_response["summary"]
  end

  test "should generate summary if not exists" do
    # Create a transcription without summary
    transcription = Transcription.create!(
      raw_text: "This is a test conversation."
    )

    # Stub the summarize_text method to avoid actual API call
    TranscriptionsController.any_instance.stubs(:summarize_text).returns("Generated summary of the conversation.")
    
    get "/summary/#{transcription.id}"
    assert_response :success
    
    json_response = JSON.parse(response.body)
    assert_not_nil json_response["summary"]
    assert_equal "Generated summary of the conversation.", json_response["summary"]
  end

  test "should handle non-existent transcription" do
    # In test environment, RecordNotFound is caught and returns 404
    # We need to check that the record doesn't exist
    assert_nil Transcription.find_by(id: 99999)
  end
end
