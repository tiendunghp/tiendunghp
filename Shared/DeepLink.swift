import Foundation

enum DeepLink: Equatable {
    static let scheme = "nhacviec"

    case quickNote
    case quickTask
    case voiceCapture
    case note(UUID)
    case task(UUID)
    case microStart(UUID)
    case sharedList(UUID)
    case sharedCapture(url: String, title: String)
    case planTab
    case planFocus(planID: UUID, stepID: UUID)

    var url: URL {
        switch self {
        case .quickNote:
            return URL(string: "\(Self.scheme)://quick-note")!
        case .quickTask:
            return URL(string: "\(Self.scheme)://quick-task")!
        case .voiceCapture:
            return URL(string: "\(Self.scheme)://voice-capture")!
        case .note(let id):
            return URL(string: "\(Self.scheme)://note/\(id.uuidString)")!
        case .task(let id):
            return URL(string: "\(Self.scheme)://task/\(id.uuidString)")!
        case .microStart(let id):
            return URL(string: "\(Self.scheme)://micro-start/\(id.uuidString)")!
        case .sharedList(let id):
            return URL(string: "\(Self.scheme)://shared-list/\(id.uuidString)")!
        case .sharedCapture(let sharedURL, let title):
            var comps = URLComponents()
            comps.scheme = Self.scheme
            comps.host = "share"
            comps.queryItems = [
                URLQueryItem(name: "url", value: sharedURL),
                URLQueryItem(name: "title", value: title)
            ]
            return comps.url ?? URL(string: "\(Self.scheme)://quick-task")!
        case .planTab:
            return URL(string: "\(Self.scheme)://plan-tab")!
        case .planFocus(let planID, let stepID):
            return URL(string: "\(Self.scheme)://plan-focus/\(planID.uuidString)/\(stepID.uuidString)")!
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
        case "voice-capture":
            self = .voiceCapture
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
        case "micro-start":
            guard let idString = pathComponents.first, let uuid = UUID(uuidString: idString) else {
                return nil
            }
            self = .microStart(uuid)
        case "shared-list":
            guard let idString = pathComponents.first, let uuid = UUID(uuidString: idString) else {
                return nil
            }
            self = .sharedList(uuid)
        case "share":
            let comps = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let sharedURL = comps?.queryItems?.first(where: { $0.name == "url" })?.value ?? ""
            let title = comps?.queryItems?.first(where: { $0.name == "title" })?.value ?? ""
            self = .sharedCapture(url: sharedURL, title: title)
        case "plan-tab":
            self = .planTab
        case "plan-focus":
            guard pathComponents.count >= 2,
                  let pUUID = UUID(uuidString: pathComponents[0]),
                  let sUUID = UUID(uuidString: pathComponents[1]) else {
                return nil
            }
            self = .planFocus(planID: pUUID, stepID: sUUID)
        default:
            return nil
        }
    }
}
