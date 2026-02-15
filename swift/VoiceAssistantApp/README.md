# VoiceAssistantApp (macOS SwiftUI)

A macOS SwiftUI app with:
- `TTS`: Speak typed text with macOS `AVSpeechSynthesizer`
- `STT`: Transcribe live microphone input with `Speech`
- `STS`: Listen -> transcribe -> send transcript to Ollama -> speak reply

The Ollama endpoint defaults to `https://localhost:11434` and model defaults to `mistral-large-3:675b-cloud`.

## Important model note
`mistral-large-3:675b-cloud` is a text model. In this app, it is used for language generation. TTS and STT are provided by Apple native frameworks.

## Run
```bash
cd swift/VoiceAssistantApp
swift run VoiceAssistantApp
```

## Permissions
The app needs microphone and speech recognition permissions for STT/STS.

If permissions do not prompt when running via `swift run`, open the package in Xcode and run it as a macOS app target so macOS can manage permissions normally.

## Endpoint behavior
- If you enter `https://localhost:11434`, the app calls `https://localhost:11434/api/generate`
- If you enter a URL that already ends with `/api/generate`, it uses it as-is

The app accepts localhost TLS certificates for development at `localhost`.
