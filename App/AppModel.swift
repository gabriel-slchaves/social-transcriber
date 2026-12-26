import Foundation
import SwiftUI
import UIKit
import WhisperKit

@MainActor
final class AppModel: ObservableObject {
    @Published var link = ""
    @Published var selectedModel: String {
        didSet { UserDefaults.standard.set(selectedModel, forKey: "selectedWhisperModel") }
    }
    @Published private(set) var isProcessing = false
    @Published private(set) var status = ""
    @Published private(set) var history: [TranscriptionRecord]
    @Published private(set) var selectedRecord: TranscriptionRecord?
    @Published var errorMessage: String?
    @Published var isShowingError = false

    private let resolver = MediaResolver()
    private let audioPreparer = AudioPreparer()
    private let historyStore = HistoryStore()
    private var whisper: WhisperKit?

    init() {
        selectedModel = UserDefaults.standard.string(forKey: "selectedWhisperModel") ?? "base"
        history = HistoryStore().load()
        selectedRecord = history.first
    }

    func pasteLink() {
        guard let value = UIPasteboard.general.string, !value.isEmpty else {
            showError("A área de transferência não contém um link.")
            return
        }
        link = value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func transcribeLink() async {
        guard let url = MediaURLClassifier.normalizedURL(from: link) else {
            showError("Cole um endereço HTTPS válido.")
            return
        }

        await process(source: url.absoluteString, title: url.host ?? "Link") {
            self.status = "Identificando a mídia no próprio iPhone…"
            let media = try await self.resolver.resolve(url)
            self.status = "Extraindo o áudio…"
            return try await self.audioPreparer.prepareRemote(media)
        }
    }

    func transcribeFile(_ url: URL, title: String? = nil, removeAfterProcessing: Bool = false) async {
        await process(
            source: url.lastPathComponent,
            title: title ?? url.deletingPathExtension().lastPathComponent
        ) {
            self.status = "Preparando o arquivo local…"
            return try await self.audioPreparer.prepareLocalFile(url)
        }

        if removeAfterProcessing {
            try? FileManager.default.removeItem(at: url)
        }
    }

    func select(_ record: TranscriptionRecord) {
        selectedRecord = record
    }

    func delete(_ record: TranscriptionRecord) {
        do {
            try historyStore.delete(record)
            history = historyStore.load()
            if selectedRecord?.id == record.id {
                selectedRecord = history.first
            }
        } catch {
            showError("Não foi possível remover esta transcrição: \(error.localizedDescription)")
        }
    }

    func reloadHistory() {
        history = historyStore.load()
        if selectedRecord == nil {
            selectedRecord = history.first
        }
    }

    private func process(
        source: String,
        title: String,
        prepareAudio: () async throws -> URL
    ) async {
        guard !isProcessing else { return }
        isProcessing = true
        errorMessage = nil
        UIApplication.shared.isIdleTimerDisabled = true

        var temporaryAudio: URL?
        defer {
            isProcessing = false
            status = ""
            UIApplication.shared.isIdleTimerDisabled = false
            if let temporaryAudio {
                try? FileManager.default.removeItem(at: temporaryAudio)
            }
        }

        do {
            let audioURL = try await prepareAudio()
            temporaryAudio = audioURL

            status = "Carregando Whisper \(selectedModel)…"
            let engine = try await loadWhisperIfNeeded()

            status = "Transcrevendo localmente no iPhone…"
            let segments = try await engine.transcribe(audioPath: audioURL.path)
            let text = segments.map(\.text).joined(separator: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)

            guard !text.isEmpty else {
                throw AppModelError.emptyTranscription
            }

            let record = TranscriptionRecord(source: source, title: title, text: text)
            try historyStore.save(record)
            history = historyStore.load()
            selectedRecord = record
        } catch {
            showError(error.localizedDescription)
        }
    }

    private func loadWhisperIfNeeded() async throws -> WhisperKit {
        if let whisper {
            return whisper
        }

        // WhisperKit downloads the chosen model once and caches it on this device.
        let engine = try await WhisperKit(WhisperKitConfig(model: selectedModel))
        whisper = engine
        return engine
    }

    private func showError(_ message: String) {
        errorMessage = message
        isShowingError = true
    }
}

private enum AppModelError: LocalizedError {
    case emptyTranscription

    var errorDescription: String? {
        switch self {
        case .emptyTranscription:
            return "O Whisper não encontrou fala reconhecível neste arquivo."
        }
    }
}
