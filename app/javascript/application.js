// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// ===== Voice Recording JS with Live Transcription =====
console.log("Voice Recording JS Loaded");

function initializeRecorder() {
  const startBtn = document.getElementById("startBtn");
  const stopBtn = document.getElementById("stopBtn");
  const liveText = document.getElementById("liveText");
  const fullText = document.getElementById("fullText");
  const summaryText = document.getElementById("summaryText");

  if (!startBtn || !stopBtn) {
    console.log("Buttons not found, skipping initialization");
    return;
  }

  let mediaRecorder;
  let allAudioChunks = [];
  let recordingStartTime;
  let recognition;
  let finalTranscript = "";

  // Setup Web Speech API (FREE and works in Chrome/Edge/Safari)
  const SpeechRecognition = window.SpeechRecognition || window.webkitSpeechRecognition;
  
  if (SpeechRecognition) {
    recognition = new SpeechRecognition();
    recognition.continuous = true;
    recognition.interimResults = true;
    recognition.lang = 'en-US';

    recognition.onstart = () => {
      console.log("✅ Speech recognition started successfully");
      finalTranscript = ""; // Reset transcript
    };

    recognition.onresult = (event) => {
      let interimTranscript = "";
      console.log("🎤 Speech detected, processing...");
      
      for (let i = event.resultIndex; i < event.results.length; i++) {
        const transcript = event.results[i][0].transcript;
        console.log(`Result ${i}: "${transcript}" (final: ${event.results[i].isFinal})`);
        
        if (event.results[i].isFinal) {
          finalTranscript += transcript + " ";
          console.log("✅ Final transcript updated:", finalTranscript);
        } else {
          interimTranscript += transcript;
        }
      }
      
      // Show live transcription
      const displayText = finalTranscript + interimTranscript;
      liveText.innerText = "🔴 Live: " + (displayText || "Listening...");
      liveText.style.color = "#f44336";
      console.log("Display text:", displayText);
    };

    recognition.onerror = (event) => {
      console.error("❌ Speech recognition error:", event.error);
      if (event.error === 'no-speech') {
        liveText.innerText = "🎤 No speech detected. Please speak louder and closer to the microphone.";
        liveText.style.color = "#ff9800";
      } else if (event.error !== 'aborted') {
        liveText.innerText = `❌ Error: ${event.error}`;
        liveText.style.color = "#f44336";
      }
    };

    recognition.onend = () => {
      console.log("Speech recognition ended. Final transcript:", finalTranscript);
    };
  } else {
    console.error("❌ Speech Recognition not supported in this browser");
    liveText.innerText = "⚠️ Speech Recognition not supported. Please use Chrome, Edge, or Safari.";
    liveText.style.color = "#ff9800";
  }

  // Function to send audio chunk for live transcription
  async function sendLiveChunk(audioBlob, isFinal = false) {
    const formData = new FormData();
    formData.append("audio", audioBlob, "audio.webm");
    formData.append("is_final", isFinal.toString());

    try {
      const resp = await fetch("/transcriptions", {
        method: "POST",
        body: formData
      });

      if (!resp.ok) {
        throw new Error(`HTTP error! status: ${resp.status}`);
      }

      const json = await resp.json();
      console.log("Received transcription:", json);
      
      if (isFinal) {
        // Final transcription - show in full text area
        console.log("Final transcription:", json.transcription);
        fullText.innerText = json.transcription;
        liveText.innerText = "✅ Recording complete!";
        liveText.style.color = "#4CAF50";

        // Get summary
        summaryText.innerText = "🤖 Generating AI summary...";
        const sresp = await fetch(`/summary/${json.id}`);
        const sjson = await sresp.json();
        summaryText.innerText = sjson.summary;
      } else {
        // Live transcription - show in live text area
        console.log("Live transcription:", json.transcription);
        liveText.innerText = "🔴 Live: " + json.transcription;
        liveText.style.color = "#f44336";
      }
    } catch (err) {
      console.error("Transcription error:", err);
      if (isFinal) {
        liveText.innerText = "❌ Error processing audio";
        liveText.style.color = "#f44336";
        fullText.innerText = `Error: ${err.message}`;
      }
    }
  }

  startBtn.addEventListener("click", async () => {
    try {
      const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
      allAudioChunks = [];
      finalTranscript = "";
      
      // Start speech recognition
      if (recognition) {
        recognition.start();
        console.log("Speech recognition started");
      }
      
      mediaRecorder = new MediaRecorder(stream, {
        mimeType: 'audio/webm'
      });

      mediaRecorder.ondataavailable = (e) => {
        if (e.data.size > 0) {
          allAudioChunks.push(e.data);
        }
      };

      mediaRecorder.onstart = () => {
        recordingStartTime = Date.now();
        liveText.innerText = "🔴 Recording... Speak now!";
        liveText.style.color = "#f44336";
        fullText.innerText = "Waiting for you to stop recording...";
        summaryText.innerText = "Summary will be generated after recording...";
      };

      mediaRecorder.onstop = async () => {
        // Stop speech recognition and wait for final results
        if (recognition) {
          recognition.stop();
        }
        
        // Wait a bit for final speech recognition results to come through
        await new Promise(resolve => setTimeout(resolve, 500));
        
        const duration = ((Date.now() - recordingStartTime) / 1000).toFixed(1);
        console.log("Final transcript before saving:", finalTranscript);
        
        liveText.innerText = `✅ Recording complete! (${duration}s)`;
        liveText.style.color = "#4CAF50";
        
        // Show final transcription
        const transcriptToSave = finalTranscript.trim() || "No speech detected. Please try again and speak clearly.";
        fullText.innerText = transcriptToSave;
        
        // Save to database
        const finalBlob = new Blob(allAudioChunks, { type: "audio/webm" });
        const formData = new FormData();
        formData.append("audio", finalBlob, "audio.webm");
        formData.append("transcription_text", transcriptToSave);
        formData.append("is_final", "true");
        
        console.log("Saving transcript:", transcriptToSave);
        
        try {
          summaryText.innerText = "🤖 Generating summary...";
          const resp = await fetch("/transcriptions", {
            method: "POST",
            body: formData
          });
          
          if (resp.ok) {
            const json = await resp.json();
            console.log("Saved with ID:", json.id);
            // Get summary
            const sresp = await fetch(`/summary/${json.id}`);
            const sjson = await sresp.json();
            summaryText.innerText = sjson.summary;
          }
        } catch (err) {
          console.error("Error saving:", err);
          summaryText.innerText = "Summary: " + (transcriptToSave.split('.')[0] || "No summary available");
        }
        
        // Stop all audio tracks
        mediaRecorder.stream.getTracks().forEach(track => track.stop());
      };

      // Start recording
      mediaRecorder.start(1000);
      startBtn.disabled = true;
      stopBtn.disabled = false;
    } catch (err) {
      console.error(err);
      liveText.innerText = "❌ Microphone access denied";
      liveText.style.color = "#f44336";
      alert("Microphone access denied or not available. Please allow microphone access and try again.");
    }
  });

  stopBtn.addEventListener("click", () => {
    if (mediaRecorder && mediaRecorder.state === "recording") {
      mediaRecorder.stop();
      startBtn.disabled = false;
      stopBtn.disabled = true;
    }
  });
}

// Initialize on page load
document.addEventListener("DOMContentLoaded", initializeRecorder);

// Re-initialize on Turbo navigation
document.addEventListener("turbo:load", initializeRecorder);
