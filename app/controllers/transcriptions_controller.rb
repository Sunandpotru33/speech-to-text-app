require 'openai'

class TranscriptionsController < ApplicationController
  skip_forgery_protection only: [:create]

  # Render the transcription page
  def index
  end

  # Receive uploaded audio chunk and transcribe (for live transcription)
  def create
    audio = params[:audio]
    is_final = params[:is_final] == 'true'
    browser_transcription = params[:transcription_text]
    
    return render json: { error: "No file uploaded" }, status: :bad_request unless audio

    # If browser provided transcription (Web Speech API), use that
    if browser_transcription.present?
      transcription_text = browser_transcription.to_s.encode('UTF-8', invalid: :replace, undef: :replace, replace: '')
    else
      # Otherwise use HuggingFace/OpenAI
      tmp_dir = Rails.root.join("tmp/uploads")
      FileUtils.mkdir_p(tmp_dir)
      file_path = tmp_dir.join("#{SecureRandom.hex}_#{audio.original_filename}")
      File.open(file_path, "wb") { |f| f.write(audio.read) }
      
      transcription_text = transcribe_audio(file_path, is_final)
      # Ensure UTF-8 encoding
      transcription_text = transcription_text.to_s.encode('UTF-8', invalid: :replace, undef: :replace, replace: '')
      
      File.delete(file_path) if file_path && File.exist?(file_path)
    end

    # Only save to database if this is the final transcription
    if is_final
      # Retry logic for database lock
      retries = 3
      begin
        transcription = Transcription.create!(raw_text: transcription_text)
        render json: { id: transcription.id, transcription: transcription.raw_text, is_final: true }
      rescue ActiveRecord::StatementInvalid => e
        if e.message.include?("database is locked") && retries > 0
          retries -= 1
          sleep(0.1)
          retry
        else
          raise
        end
      end
    else
      # For live chunks, just return the transcription without saving
      render json: { transcription: transcription_text, is_final: false }
    end
  end

  # Return summary for a given transcription
  def summary
    transcription = Transcription.find(params[:id])

    if transcription.summary.blank?
      transcription.update(summary: summarize_text(transcription.raw_text))
    end

    render json: { summary: transcription.summary }
  end

  private

  # Call transcription API based on service configured
  def transcribe_audio(file_path, is_final = false)
    service = ENV['TRANSCRIPTION_SERVICE'] || 'browser'
    
    case service
    when 'huggingface'
      transcribe_with_huggingface(file_path)
    when 'openai'
      transcribe_with_openai(file_path)
    when 'browser'
      "Browser transcription" # Placeholder, actual transcription done in browser
    else
      "Transcription service not configured"
    end
  end

  # HuggingFace Whisper API (FREE!)
  def transcribe_with_huggingface(file_path)
    require 'net/http'
    require 'json'
    
    api_key = ENV['HUGGINGFACE_API_KEY']
    return "Please set HUGGINGFACE_API_KEY in .env file" if api_key.blank? || api_key == "your_huggingface_token_here"
    
    # Use HuggingFace Inference API (correct endpoint)
    url = URI("https://api-inference.huggingface.co/models/openai/whisper-base")
    
    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true
    http.read_timeout = 120 # Whisper can take time, especially on first request
    
    request = Net::HTTP::Post.new(url)
    request["Authorization"] = "Bearer #{api_key}"
    request.body = File.binread(file_path) # Send raw binary audio
    
    response = http.request(request)
    
    if response.code == "200"
      # Force UTF-8 encoding on response
      response.body.force_encoding('UTF-8')
      result = JSON.parse(response.body)
      text = result["text"] || "No transcription returned"
      # Ensure the text is valid UTF-8
      return text.encode('UTF-8', invalid: :replace, undef: :replace, replace: '')
    elsif response.code == "503"
      # Model is loading (cold start)
      return "Model is loading, please wait 20 seconds and try again..."
    else
      Rails.logger.error("HuggingFace API Error: #{response.code} - #{response.body[0..200]}")
      return "Transcription failed. Please try again in a moment."
    end
  rescue => e
    Rails.logger.error("HuggingFace transcription error: #{e.message}")
    return "Error: #{e.message}"
  end

  # OpenAI Whisper API (requires credits)
  def transcribe_with_openai(file_path)
    client = OpenAI::Client.new(api_key: ENV['OPENAI_API_KEY'])
    response = client.audio.transcriptions.create(
      file: File.open(file_path, "rb"),
      model: "whisper-1"
    )
    response.text || "Transcription failed"
  end

  # Call summarization API
  def summarize_text(text)
    service = ENV['TRANSCRIPTION_SERVICE'] || 'browser'
    
    if service == 'browser'
      # Simple extractive summary for browser mode
      sentences = text.split(/[.!?]+/).map(&:strip).reject(&:empty?)
      return sentences.first(2).join('. ') + '.' if sentences.length > 1
      return text
    else
      # Use HuggingFace for free summarization
      summarize_with_huggingface(text)
    end
  end

  # HuggingFace Summarization (FREE!)
  def summarize_with_huggingface(text)
    require 'net/http'
    require 'json'
    
    api_key = ENV['HUGGINGFACE_API_KEY']
    return "Please set HUGGINGFACE_API_KEY to enable summarization" if api_key.blank? || api_key == "your_huggingface_token_here"
    
    # Use a smaller, faster summarization model
    url = URI("https://api-inference.huggingface.co/models/sshleifer/distilbart-cnn-12-6")
    
    http = Net::HTTP.new(url.host, url.port)
    http.use_ssl = true
    http.read_timeout = 60
    
    request = Net::HTTP::Post.new(url)
    request["Authorization"] = "Bearer #{api_key}"
    request["Content-Type"] = "application/json"
    request.body = JSON.generate({
      inputs: text[0..1000], # Limit input length
      parameters: {
        max_length: 100,
        min_length: 20
      }
    })
    
    response = http.request(request)
    
    if response.code == "200"
      result = JSON.parse(response.body)
      return result[0]["summary_text"] || "No summary generated"
    elsif response.code == "503"
      return "Summary model is loading, showing excerpt: #{text[0..150]}..."
    else
      Rails.logger.error("HuggingFace Summary Error: #{response.code}")
      return "Summary: #{text[0..200]}..." # Fallback to truncated text
    end
  rescue => e
    Rails.logger.error("HuggingFace summary error: #{e.message}")
    return "Summary: #{text[0..200]}..."
  end
end
