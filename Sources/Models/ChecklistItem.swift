import Foundation

struct ChecklistItem: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var title: String
    var isDone: Bool

    init(id: UUID = UUID(), title: String, isDone: Bool = false) {
        self.id = id
        self.title = title
        self.isDone = isDone
    }

    static func defaultYouTubeChecklist(for format: VideoFormat = .shorts) -> [ChecklistItem] {
        switch format {
        case .shorts:
            return [
                ChecklistItem(title: "Hook 3 detik pertama & pacing oke"),
                ChecklistItem(title: "Video vertikal 9:16 selesai render"),
                ChecklistItem(title: "Caption / subtitle & audio dicek"),
                ChecklistItem(title: "Judul, hashtag & jadwal Studio siap")
            ]
        case .longForm:
            return [
                ChecklistItem(title: "Video selesai render & cek audio"),
                ChecklistItem(title: "Thumbnail kontras & terbaca siap"),
                ChecklistItem(title: "Judul, deskripsi, chapter & tag siap"),
                ChecklistItem(title: "End screen, kartu & jadwal Studio siap")
            ]
        }
    }
}
