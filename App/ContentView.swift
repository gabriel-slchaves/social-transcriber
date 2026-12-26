import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    @State private var isFileImporterPresented = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isLoadingPhoto = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    intro
                    inputCard
                    modelPicker
                    actionButton

                    if model.isProcessing || isLoadingPhoto {
                        processingCard
                    }

                    if let selected = model.selectedRecord {
                        transcriptCard(selected)
                    }

                    if !model.history.isEmpty {
                        historySection
                    }

                    privacyNote
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("Social Transcriber")
            .navigationBarTitleDisplayMode(.inline)
            .fileImporter(
                isPresented: $isFileImporterPresented,
                allowedContentTypes: [.audio, .movie, .video],
                allowsMultipleSelection: false,
                onCompletion: handleFileImport
            )
            .onChange(of: selectedPhoto) { item in
                guard let item else { return }
                Task { await handlePhotoImport(item) }
            }
            .alert(
                "Não foi possível processar",
                isPresented: $model.isShowingError
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(model.errorMessage ?? "Ocorreu um erro inesperado.")
            }
            .onAppear {
                model.reloadHistory()
            }
        }
        .tint(.green)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "waveform")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Áudio em texto. Sem nuvem.")
                    .font(.headline)
            }

            Text("Cole um link público ou escolha um arquivo do iPhone. A extração e a transcrição acontecem no próprio aparelho.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("LINK DO VÍDEO")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField("https://…", text: $model.link, axis: .vertical)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)
                .lineLimit(2...4)
                .padding(12)
                .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

            HStack {
                Button {
                    model.pasteLink()
                } label: {
                    Label("Colar link", systemImage: "doc.on.clipboard")
                }
                .buttonStyle(.bordered)

                Spacer()

                PhotosPicker(selection: $selectedPhoto, matching: .videos, photoLibrary: .shared()) {
                    Label("Fotos", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.bordered)
                .disabled(model.isProcessing || isLoadingPhoto)
            }

            Button {
                isFileImporterPresented = true
            } label: {
                Label("Importar áudio ou vídeo de Arquivos", systemImage: "folder")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .disabled(model.isProcessing || isLoadingPhoto)
        }
        .padding(16)
        .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var modelPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MODELO DE TRANSCRIÇÃO")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Picker("Modelo", selection: $model.selectedModel) {
                Text("Tiny").tag("tiny")
                Text("Base").tag("base")
                Text("Small").tag("small")
            }
            .pickerStyle(.segmented)

            Text("Tiny é mais rápido; Small tende a ser mais preciso. O modelo escolhido é baixado uma vez e fica armazenado no iPhone.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var actionButton: some View {
        Button {
            Task { await model.transcribeLink() }
        } label: {
            HStack {
                Spacer()
                if model.isProcessing {
                    ProgressView().tint(.white)
                    Text("Processando…")
                } else {
                    Image(systemName: "text.alignleft")
                    Text("Transcrever link")
                }
                Spacer()
            }
            .font(.headline)
            .padding(.vertical, 15)
        }
        .buttonStyle(.borderedProminent)
        .tint(.green)
        .disabled(
            model.isProcessing
                || isLoadingPhoto
                || model.link.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
    }

    private var processingCard: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text(isLoadingPhoto ? "Importando vídeo da Fototeca…" : (model.status.isEmpty ? "Processando…" : model.status))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func transcriptCard(_ record: TranscriptionRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(record.title)
                        .font(.headline)
                    Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                ShareLink(item: record.text) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title3)
                }
                .accessibilityLabel("Compartilhar transcrição")
            }

            Text(record.text)
                .font(.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Button {
                    UIPasteboard.general.string = record.text
                } label: {
                    Label("Copiar texto", systemImage: "doc.on.doc")
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(role: .destructive) {
                    model.delete(record)
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Excluir transcrição")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("HISTÓRICO LOCAL")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(model.history) { record in
                Button {
                    model.select(record)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "doc.text")
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(record.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text(record.createdAt.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if model.selectedRecord?.id == record.id {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                    }
                    .padding(.vertical, 7)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var privacyNote: some View {
        Label("Sem conta, sem telemetria e sem envio de áudio para servidores.", systemImage: "lock.shield")
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            Task { await model.transcribeFile(url) }
        case .failure(let error):
            model.errorMessage = error.localizedDescription
            model.isShowingError = true
        }
    }

    private func handlePhotoImport(_ item: PhotosPickerItem) async {
        isLoadingPhoto = true
        defer {
            isLoadingPhoto = false
            selectedPhoto = nil
        }

        do {
            guard let imported = try await item.loadTransferable(type: ImportedMovie.self) else {
                throw PhotoImportError.unavailable
            }
            await model.transcribeFile(
                imported.url,
                title: "Vídeo da Fototeca",
                removeAfterProcessing: true
            )
        } catch {
            model.errorMessage = error.localizedDescription
            model.isShowingError = true
        }
    }
}

private enum PhotoImportError: LocalizedError {
    case unavailable

    var errorDescription: String? {
        "Não foi possível importar este vídeo da Fototeca. Tente salvá-lo no app Arquivos."
    }
}
