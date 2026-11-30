import Foundation
import SwiftData

@Model
final class YouTubeChannel {
    @Attribute(.unique) var id: UUID
    var name: String
    var handle: String
    var notes: String

    init(name: String, handle: String = "", notes: String = "") {
        self.id = UUID()
        self.name = name
        self.handle = handle
        self.notes = notes
    }

    var channelURL: URL? {
        guard !handle.isEmpty else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.youtube.com"
        components.path = "/\(handle)"
        return components.url
    }
}
