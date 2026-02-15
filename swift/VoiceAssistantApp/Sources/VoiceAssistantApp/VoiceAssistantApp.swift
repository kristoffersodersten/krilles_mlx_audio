import Observation
import SwiftUI

@MainActor
@Observable
final class AppModel {
    var endpoint = "https://localhost:11434"
    var model = "mistral-large-3:675b-cloud"

    var promptText = ""
    var transcriptText = ""
    var responseText = ""
    var status = "Ready"

    var isListening = false
    var isRunningSTS = false
    var isSpeaking = false

    private let ollama = OllamaClient()
    private let recognizer = SpeechRecognizer()
    private let speaker = SpeechSynthesizer()

    init() {
        speaker.onSpeakingChanged = { [weak self] speaking in
            Task { @MainActor in
                self?.isSpeaking = speaking
            }
        }
    }

    func askOllamaFromPrompt() async {
        await runOllama(with: promptText)
    }

    func toggleSTT() async {
        if isListening {
            recognizer.stop()
            isListening = false
            status = "STT stopped"
            return
        }

        do {
            status = "Requesting speech permissions..."
            try await recognizer.requestPermissions()

            status = "Listening..."
            try recognizer.start { [weak self] text in
                Task { @MainActor in
                    self?.transcriptText = text
                }
            }
            isListening = true
        } catch {
            status = "STT error: \(error.localizedDescription)"
        }
    }

    func toggleSTS() async {
        if isRunningSTS {
            recognizer.stop()
            isRunningSTS = false
            status = "Processing STS transcript..."
            let transcript = recognizer.lastTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
            transcriptText = transcript
            guard !transcript.isEmpty else {
                status = "No transcript captured"
                return
            }
            await runOllama(with: transcript)
            speakResponse()
            return
        }

        do {
            status = "Requesting speech permissions..."
            try await recognizer.requestPermissions()

            transcriptText = ""
            status = "STS listening..."
            try recognizer.start { [weak self] text in
                Task { @MainActor in
                    self?.transcriptText = text
                }
            }
            isRunningSTS = true
        } catch {
            status = "STS error: \(error.localizedDescription)"
        }
    }

    func speakPrompt() {
        let text = promptText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            status = "Prompt text is empty"
            return
        }

        status = "Speaking prompt"
        speaker.speak(text)
    }

    func speakResponse() {
        let text = responseText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            status = "Response text is empty"
            return
        }

        status = "Speaking response"
        speaker.speak(text)
    }

    func stopSpeech() {
        speaker.stop()
        status = "Speech stopped"
    }

    private func runOllama(with prompt: String) async {
        let trimmed = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            status = "Input text is empty"
            return
        }

        status = "Sending request to Ollama..."

        do {
            let text = try await ollama.generate(baseURL: endpoint, model: model, prompt: trimmed)
            responseText = text
            status = "Received Ollama response"
        } catch {
            status = "Ollama error: \(error.localizedDescription)"
        }
    }
}

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                GroupBox("Model Configuration") {
                    Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 8) {
                        GridRow {
                            Text("Endpoint")
                                .foregroundStyle(.secondary)
                            TextField("https://localhost:11434", text: $model.endpoint)
                                .textFieldStyle(.roundedBorder)
                        }
                        GridRow {
                            Text("Model")
                                .foregroundStyle(.secondary)
                            TextField("mistral-large-3:675b-cloud", text: $model.model)
                                .textFieldStyle(.roundedBorder)
                        }
                    }
                }

                GroupBox("Input") {
                    TextEditor(text: $model.promptText)
                        .font(.body)
                        .frame(minHeight: 120)
                }

                HStack(spacing: 10) {
                    Button("Ask Ollama") {
                        Task { await model.askOllamaFromPrompt() }
                    }
                    .keyboardShortcut(.return, modifiers: [.command])

                    Button(model.isListening ? "Stop STT" : "Start STT") {
                        Task { await model.toggleSTT() }
                    }

                    Button(model.isRunningSTS ? "Stop STS + Respond" : "Start STS") {
                        Task { await model.toggleSTS() }
                    }

                    Button("Speak Input") {
                        model.speakPrompt()
                    }

                    Button("Speak Response") {
                        model.speakResponse()
                    }

                    Button("Stop Audio") {
                        model.stopSpeech()
                    }
                    .disabled(!model.isSpeaking)
                }

                GroupBox("Transcript") {
                    TextEditor(text: $model.transcriptText)
                        .font(.body)
                        .frame(minHeight: 100)
                }

                GroupBox("Ollama Response") {
                    TextEditor(text: $model.responseText)
                        .font(.body)
                        .frame(minHeight: 160)
                }

                HStack {
                    Label(model.status, systemImage: "info.circle")
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }
            .padding(20)
            .navigationTitle("Voice Assistant")
        }
        .frame(minWidth: 900, minHeight: 760)
    }
}

@main
struct VoiceAssistantApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView(model: model)
        }
        .windowResizability(.contentSize)
    }
}
