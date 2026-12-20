import Foundation

// MARK: - Roles & shared enums

enum UserRole: String, Codable, CaseIterable, Identifiable {
    case teacher = "教师"
    case parent = "家长"
    case student = "学生"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .teacher: return "person.crop.rectangle.stack.fill"
        case .parent: return "figure.2.and.child.holdinghands"
        case .student: return "backpack.fill"
        }
    }
    var subtitle: String {
        switch self {
        case .teacher: return "管理班级、考勤、通知与班牌"
        case .parent: return "查看孩子动态、请假与留言"
        case .student: return "课表、目标、评价与班级相册"
        }
    }
}

enum AttendanceStatus: String, Codable, CaseIterable, Identifiable {
    case present = "已到"
    case late = "迟到"
    case absent = "缺勤"
    case leave = "请假"
    var id: String { rawValue }
}

enum LeaveStatus: String, Codable, CaseIterable, Identifiable {
    case pending = "待审批"
    case approved = "已通过"
    case rejected = "已驳回"
    var id: String { rawValue }
}

enum Weekday: Int, Codable, CaseIterable, Identifiable {
    case monday = 1, tuesday, wednesday, thursday, friday
    var id: Int { rawValue }
    var title: String { ["周一", "周二", "周三", "周四", "周五"][rawValue - 1] }
    static var today: Weekday {
        let day = Calendar.current.component(.weekday, from: Date()) // 1=Sun
        return Weekday(rawValue: min(max(day - 1, 1), 5)) ?? .monday
    }
}

// MARK: - Domain models (all Codable for local persistence + API decoding)

struct AppUser: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var role: UserRole
    var phone: String
    var school: String
    var className: String
    var avatarSymbol: String = "person.crop.circle.fill"
}

struct Student: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var number: Int
    var gender: String
    var guardian: String
    var guardianPhone: String
    var points: Int
    var goal: String
    var attendance: AttendanceStatus
    var checkInTime: String?
}

struct Lesson: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var weekday: Weekday
    var period: Int
    var subject: String
    var teacher: String
    var room: String
    var start: String
    var end: String
}

struct Notice: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var body: String
    var author: String
    var date: Date
    var isPinned: Bool
    var isFullscreenPoster: Bool
    var category: String
}

struct LeaveRequest: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var studentName: String
    var type: String
    var reason: String
    var start: Date
    var end: Date
    var applicant: String
    var status: LeaveStatus
    var createdAt: Date
}

struct ChatMessage: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var sender: String
    var text: String
    var date: Date
    var isMine: Bool
}

struct Conversation: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var subtitle: String
    var symbol: String
    var unread: Int
    var messages: [ChatMessage]
    var lastMessage: String { messages.last?.text ?? "" }
}

struct AlbumItem: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var caption: String
    var date: Date
    var symbol: String
    var hue: Double
    /// Optional user-picked photo (JPEG data). Seed items use gradient + symbol.
    var imageData: Data?
}

struct EvaluationRecord: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var studentName: String
    var delta: Int
    var reason: String
    var teacher: String
    var date: Date
}

struct DutyAssignment: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var weekday: Weekday
    var students: [String]
    var task: String
    var done: Bool
}

struct ClassDevice: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var name: String
    var location: String
    var isOnline: Bool
    var isPoweredOn: Bool
    var posterMode: Bool
    var volume: Double
    var brightness: Double
    var firmware: String
}

/// Whole app state snapshot persisted to UserDefaults (swap for your backend sync).
struct AppSnapshot: Codable {
    var user: AppUser?
    var students: [Student]
    var lessons: [Lesson]
    var notices: [Notice]
    var leaves: [LeaveRequest]
    var conversations: [Conversation]
    var album: [AlbumItem]
    var evaluations: [EvaluationRecord]
    var duties: [DutyAssignment]
    var devices: [ClassDevice]
    var classMotto: String
    var notificationsEnabled: Bool
    var apiBaseURL: String
    var useBackend: Bool
    var authToken: String?
}

/// GET /class/bootstrap 的响应（与后端 Backend/server.py 对应）
struct Bootstrap: Codable {
    var students: [Student]
    var lessons: [Lesson]
    var notices: [Notice]
    var leaves: [LeaveRequest]
    var conversations: [Conversation]
    var album: [AlbumItem]
    var evaluations: [EvaluationRecord]
    var duties: [DutyAssignment]
    var devices: [ClassDevice]
    var classMotto: String
    var notificationsEnabled: Bool
}

// MARK: - Formatting helpers

enum Fmt {
    static func date(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日 EEE"; return f.string(from: d)
    }
    static func dateTime(_ d: Date) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日 HH:mm"; return f.string(from: d)
    }
    static func time(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d)
    }
}
