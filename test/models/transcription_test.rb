require "test_helper"

class TranscriptionTest < ActiveSupport::TestCase
  test "should create transcription with raw_text" do
    transcription = Transcription.create(raw_text: "Test transcription text")
    assert transcription.persisted?
    assert_equal "Test transcription text", transcription.raw_text
  end

  test "should allow summary to be nil initially" do
    transcription = Transcription.create(raw_text: "Test text")
    assert_nil transcription.summary
  end

  test "should update summary" do
    transcription = Transcription.create(raw_text: "Test text")
    transcription.update(summary: "Test summary")
    assert_equal "Test summary", transcription.summary
  end
end
