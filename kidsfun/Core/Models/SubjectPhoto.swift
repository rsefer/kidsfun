import Foundation

/// One Wikipedia/Commons photo shown as a slide.
nonisolated struct SubjectPhoto: Identifiable, Hashable, Sendable {
    /// Commons file title, e.g. "File:Gorilla 036.jpg".
    let id: String
    let imageURL: URL
    let caption: String
    /// Attribution line ("Photo: Jane Doe · CC BY-SA 4.0"), shown small beneath the caption.
    let credit: String?
    let width: Int
    let height: Int
}
