import Foundation

enum DeepLink: Equatable {
    static let scheme = "nhacviec"

    case quickNote
    case quickTask
    case note(UUID)
    case task(UUID)

    var url: URL {
        switch self {
        case .quickNote:
            return URL(string: "\(Self.scheme)://quick-note")!
        case .quickTask:
            return URL(string: "\(Self.scheme)://quick-task")!
        case .note(let id):
            return URL(string: "\(Self.scheme)://note/\(id.uuidString)")!
        case .task(let id):
            return URL(string: "\(Self.scheme)://task/\(id.uuidString)")!
        }
    }

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        let host = url.host?.lowercased() ?? ""
        let pathComponents = url.pathComponents.filter { $0 != "/" }

        switch host {
        case "quick-note":
            self = .quickNote
        case "quick-task":
            self = .quickTask
        case "note":
            guard let idString = pathComponents.first, let uuid = UUID(uuidString: idString) else {
                return nil
            }
            self = .note(uuid)
        case "task":
            guard let idString = pathComponents.first, let uuid = UUID(uuidString: idString) else {
                return nil
            }
            self = .task(uuid)
        default:
            return nil
        }
    }
}
