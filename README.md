# Voice Transcription & Summarization Web App

A Ruby on Rails application that allows users to record their voice and get real-time transcription using **Browser Web Speech API** (100% FREE, works offline). Optional support for HuggingFace API or OpenAI Whisper API.

## Features

- 🎤 Browser-based voice recording with microphone access
- ⚡ **Real-time live transcription** as you speak (using Web Speech API)
- 🤖 Automatic conversation summarization
- 🎨 Clean, modern UI with start/stop recording controls
- 💾 Persistent storage of transcriptions and summaries
- 🆓 **100% FREE** - No API keys required for basic usage
- 🌐 Works offline (browser-based transcription)

## Tech Stack

- Ruby 3.4.6
- Rails 7.1.5+
- SQLite3
- **Web Speech API** (Browser-based, FREE)
- HuggingFace API (Optional, FREE tier available)
- OpenAI API (Optional, requires credits)
- Vanilla JavaScript (no heavy frameworks)
- Hotwire/Turbo

## Prerequisites

- Ruby 3.4.6
- Rails 7.1+
- Modern browser (Chrome, Edge, or Safari for best Web Speech API support)
- Optional: HuggingFace API token (FREE) or OpenAI API key (paid)

## Setup

1. Clone the repository

2. Install dependencies:
   ```bash
   bundle install
   ```

3. Configure transcription service in `.env`:

   **Option 1: Browser Speech Recognition (FREE, Default)**
   ```bash
   TRANSCRIPTION_SERVICE="browser"
   ```
   No API key needed! Works completely offline.

   **Option 2: HuggingFace API (FREE)**
   ```bash
   TRANSCRIPTION_SERVICE="huggingface"
   HUGGINGFACE_API_KEY="your_huggingface_token_here"
   ```
   Get your FREE token at: https://huggingface.co/settings/tokens

   **Option 3: OpenAI API (Paid)**
   ```bash
   TRANSCRIPTION_SERVICE="openai"
   OPENAI_API_KEY="your_openai_api_key_here"
   ```

4. Create and migrate the database:
   ```bash
   rails db:create
   rails db:migrate
   ```

5. Start the Rails server:
   ```bash
   rails server
   ```

6. Visit `http://localhost:3000` or `http://localhost:3000/transcribe`

## Usage

1. Click **"Start Listening"** to begin recording
2. Grant microphone permissions when prompted
3. **Speak clearly** into your microphone
4. Watch your words appear in **real-time** in the "Live Transcription" section
5. Click **"Stop Listening"** when done
6. View the complete transcription and AI-generated summary

## API Endpoints

- `GET /` or `GET /transcribe` - Main page with recording interface
- `POST /transcriptions` - Upload audio and get transcription
- `GET /summary/:id` - Get or generate summary for a transcription

## Running Tests

```bash
rails test
```

The test suite includes:
- Controller tests for all endpoints
- Model tests for Transcription
- Mocked API calls to avoid hitting external services during tests

## Project Structure

```
app/
├── controllers/
│   └── transcriptions_controller.rb  # Main controller
├── models/
│   └── transcription.rb              # Transcription model
├── views/
│   └── transcriptions/
│       └── index.html.erb            # Main UI
└── javascript/
    └── application.js                # Client-side recording & speech recognition

test/
├── controllers/
│   └── transcriptions_controller_test.rb
├── models/
│   └── transcription_test.rb
└── fixtures/
    └── transcriptions.yml

config/
└── routes.rb                         # API routes

db/
└── schema.rb                         # Database schema
```

## How It Works

### Browser Mode (Default, FREE)
1. User clicks "Start Listening" which triggers:
   - Browser's MediaRecorder API (for audio recording)
   - Web Speech Recognition API (for real-time transcription)
2. As user speaks, transcription appears **live** in the UI
3. Audio is recorded in WebM format
4. On "Stop Listening":
   - Final transcription is captured from Speech Recognition
   - Audio and transcription are sent to `/transcriptions` endpoint
   - Backend saves to database
5. Frontend requests summary from `/summary/:id`
6. Simple extractive summary is generated
7. Results displayed to user

### HuggingFace Mode (FREE)
1. Same recording process as Browser mode
2. Audio sent to HuggingFace Whisper API for transcription
3. HuggingFace BART model generates summary
4. First request may take 20-30 seconds (model cold start)

### OpenAI Mode (Paid)
1. Same recording process
2. Audio sent to OpenAI Whisper API
3. GPT-4o-mini generates summary
4. Requires OpenAI credits

## Browser Compatibility

| Browser | Web Speech API | Recommended |
|---------|---------------|-------------|
| Chrome  | ✅ Full support | ✅ Yes |
| Edge    | ✅ Full support | ✅ Yes |
| Safari  | ✅ Full support | ✅ Yes |
| Firefox | ⚠️ Limited | ❌ No |

## Troubleshooting

### "No speech detected"
- Speak **louder** and **closer** to your microphone
- Check microphone permissions in browser settings
- Test your microphone at https://www.onlinemictest.com/

### Speech recognition not working
- Use Chrome, Edge, or Safari
- Check browser console (F12) for errors
- Ensure microphone permissions are granted

### HuggingFace API slow
- First request takes 20-30 seconds (model loading)
- Subsequent requests are faster
- Consider using browser mode for instant results

## Features Comparison

| Feature | Browser Mode | HuggingFace | OpenAI |
|---------|-------------|-------------|---------|
| Cost | FREE | FREE | Paid |
| Speed | Instant | 5-30s | 2-5s |
| Accuracy | Good | Very Good | Excellent |
| Offline | ✅ Yes | ❌ No | ❌ No |
| API Key | ❌ No | ✅ Yes (Free) | ✅ Yes (Paid) |

## License

This project is for educational purposes.

## Credits

Built with:
- Ruby on Rails 7.1+
- Web Speech API
- HuggingFace Inference API
- OpenAI API
