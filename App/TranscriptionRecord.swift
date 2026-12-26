import Foundation

struct TranscriptionRecord: Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let source: String
    let title: String
    let text: String

    init(id: UUID = UUID(), createdAt: Date = Date(), source: String, title: String, text: String) {
        self.id = id
        self.createdAt = createdAt
        self.source = source
        self.title = title
        self.text = text
    }
}
