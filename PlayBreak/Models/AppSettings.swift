import Foundation

struct AppSettings: Codable, Equatable {
    var gameplay: Double = 1200
    var breakDuration: Double = 600
    var warning: Double = 60
    var monitoring = true
    var enforcement = true
    var notifications = true
    var message = "Give your eyes some rest. Read a book, stretch your body, drink some water, or look outside."
}

enum SessionState: String, Codable {
    case idle, playing, paused, takingBreak
    var title: String { self == .takingBreak ? "Break" : rawValue.capitalized }
}

struct SessionSnapshot: Codable, Equatable {
    var remaining: Double
    var breakEnd: Date?
    var started = false
    var warned = false
    var day: Date
    var total: Double = 0
    var completed = 0
}
