import Foundation
import SwiftUI

/// Single source of truth. 纯本地版：全部数据保存在设备本地，无需服务器。
@MainActor
final class AppStore: ObservableObject {
    @Published var user: AppUser? { didSet { save() } }
    @Published var students: [Student] = [] { didSet { save() } }
    @Published var lessons: [Lesson] = [] { didSet { save() } }
    @Published var notices: [Notice] = [] { didSet { save() } }
    @Published var leaves: [LeaveRequest] = [] { didSet { save() } }
    @Published var conversations: [Conversation] = [] { didSet { save() } }
    @Published var album: [AlbumItem] = [] { didSet { save() } }
    @Published var evaluations: [EvaluationRecord] = [] { didSet { save() } }
    @Published var duties: [DutyAssignment] = [] { didSet { save() } }
    @Published var devices: [ClassDevice] = [] { didSet { save() } }
    @Published var classMotto: String = "" { didSet { save() } }
    @Published var notificationsEnabled: Bool = true { didSet { save() } }

    private let key = "seewo.cloudclass.snapshot.v3"
    private var loading = true

    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let snap = try? JSONDecoder().decode(AppSnapshot.self, from: data) {
            apply(snap)
        } else {
            apply(Self.seed())
        }
        loading = false
    }

    private func apply(_ s: AppSnapshot) {
        user = s.user; students = s.students; lessons = s.lessons; notices = s.notices
        leaves = s.leaves; conversations = s.conversations; album = s.album
        evaluations = s.evaluations; duties = s.duties; devices = s.devices
        classMotto = s.classMotto; notificationsEnabled = s.notificationsEnabled
    }

    private func save() {
        guard !loading else { return }
        let snap = AppSnapshot(user: user, students: students, lessons: lessons, notices: notices,
                               leaves: leaves, conversations: conversations, album: album,
                               evaluations: evaluations, duties: duties, devices: devices,
                               classMotto: classMotto, notificationsEnabled: notificationsEnabled)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    func resetDemoData() { loading = true; apply(Self.seed(keepUser: user)); loading = false; save() }

    // MARK: Derived
    var isTeacher: Bool { user?.role == .teacher }
    var presentCount: Int { students.filter { $0.attendance == .present || $0.attendance == .late }.count }
    var pendingLeaves: [LeaveRequest] { leaves.filter { $0.status == .pending } }
    var unreadCount: Int { conversations.reduce(0) { $0 + $1.unread } }
    func lessons(on day: Weekday) -> [Lesson] { lessons.filter { $0.weekday == day }.sorted { $0.period < $1.period } }
    var sortedNotices: [Notice] { notices.sorted { ($0.isPinned ? 1 : 0, $0.date) > ($1.isPinned ? 1 : 0, $1.date) } }
    var leaderboard: [Student] { students.sorted { $0.points > $1.points } }

    // MARK: Auth（本地演示登录）
    func login(name: String, role: UserRole, phone: String, code: String = "1234") {
        user = AppUser(name: name.isEmpty ? defaultName(for: role) : name, role: role,
                       phone: phone, school: "阳光实验小学", className: "三年级（2）班")
    }
    func logout() { user = nil }
    private func defaultName(for role: UserRole) -> String {
        switch role { case .teacher: return "李老师"; case .parent: return "王小明家长"; case .student: return "王小明" }
    }

    // MARK: Mutations
    func setAttendance(_ student: Student, _ status: AttendanceStatus) {
        guard let i = students.firstIndex(where: { $0.id == student.id }) else { return }
        students[i].attendance = status
        students[i].checkInTime = (status == .present || status == .late) ? Fmt.time(Date()) : nil
    }
    func addLesson(_ lesson: Lesson) { lessons.append(lesson) }
    func deleteLesson(_ lesson: Lesson) { lessons.removeAll { $0.id == lesson.id } }
    func publishNotice(title: String, body: String, category: String, pinned: Bool, poster: Bool) {
        let notice = Notice(title: title, body: body, author: user?.name ?? "老师", date: Date(),
                            isPinned: pinned, isFullscreenPoster: poster, category: category)
        notices.insert(notice, at: 0)
        if poster {
            for i in devices.indices {
                devices[i].posterMode = true
            }
        }
    }
    func deleteNotice(_ notice: Notice) { notices.removeAll { $0.id == notice.id } }
    func submitLeave(student: String, type: String, reason: String, start: Date, end: Date) {
        let leave = LeaveRequest(studentName: student, type: type, reason: reason, start: start, end: end,
                                 applicant: user?.name ?? "家长", status: .pending, createdAt: Date())
        leaves.insert(leave, at: 0)
    }
    func decideLeave(_ leave: LeaveRequest, approved: Bool) {
        guard let i = leaves.firstIndex(where: { $0.id == leave.id }) else { return }
        leaves[i].status = approved ? .approved : .rejected
        if approved, let s = students.firstIndex(where: { $0.name == leave.studentName }) {
            students[s].attendance = .leave
        }
    }
    func sendMessage(in conversation: Conversation, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let i = conversations.firstIndex(where: { $0.id == conversation.id }) else { return }
        conversations[i].messages.append(ChatMessage(sender: user?.name ?? "我", text: trimmed, date: Date(), isMine: true))
    }
    func markRead(_ conversation: Conversation) {
        guard let i = conversations.firstIndex(where: { $0.id == conversation.id }),
              conversations[i].unread != 0 else { return }
        conversations[i].unread = 0
    }
    func addAlbumItem(title: String, caption: String, imageData: Data?) {
        let item = AlbumItem(title: title, caption: caption, date: Date(), symbol: "photo.fill",
                             hue: Double.random(in: 0...1), imageData: imageData)
        album.insert(item, at: 0)
    }
    func deleteAlbumItem(_ item: AlbumItem) { album.removeAll { $0.id == item.id } }
    func evaluate(_ student: Student, delta: Int, reason: String) {
        guard let i = students.firstIndex(where: { $0.id == student.id }) else { return }
        students[i].points = max(0, students[i].points + delta)
        let record = EvaluationRecord(studentName: student.name, delta: delta, reason: reason,
                                      teacher: user?.name ?? "老师", date: Date())
        evaluations.insert(record, at: 0)
    }
    func toggleDuty(_ duty: DutyAssignment) {
        guard let i = duties.firstIndex(where: { $0.id == duty.id }) else { return }
        duties[i].done.toggle()
    }
    func updateDevice(_ device: ClassDevice) {
        guard let i = devices.firstIndex(where: { $0.id == device.id }) else { return }
        devices[i] = device
    }
    func updateGoal(student: Student, goal: String) {
        guard let i = students.firstIndex(where: { $0.id == student.id }) else { return }
        students[i].goal = goal
    }

    // MARK: Seed data
    static func seed(keepUser: AppUser? = nil) -> AppSnapshot {
        let names = ["王小明", "李小红", "张子涵", "刘一诺", "陈思远", "杨雨桐", "周子墨", "吴佳怡",
                     "郑浩然", "孙诗涵", "胡天宇", "朱可馨", "郭子睿", "何欣怡", "罗俊杰", "梁雅婷"]
        let goals = ["数学口算全对", "每天读课外书20分钟", "字写得更工整", "跳绳一分钟150个",
                     "背完本周古诗", "上课积极举手", "英语单词打卡21天", "帮助同学一次"]
        let students = names.enumerated().map { i, name in
            Student(name: name, number: i + 1, gender: i % 2 == 0 ? "男" : "女",
                    guardian: "\(name.prefix(1))家长", guardianPhone: "138****\(1000 + i * 37)",
                    points: 96 - i * 3, goal: goals[i % goals.count],
                    attendance: i == 13 ? .leave : (i == 4 ? .late : .present),
                    checkInTime: i == 13 ? nil : "07:\(40 + i % 18)")
        }
        let subjects: [(String, String)] = [("语文", "李老师"), ("数学", "王老师"), ("英语", "Miss Chen"),
                                            ("科学", "赵老师"), ("体育", "刘老师"), ("美术", "周老师"),
                                            ("音乐", "吴老师"), ("道德与法治", "李老师")]
        let times = [("08:00", "08:40"), ("08:50", "09:30"), ("09:50", "10:30"),
                     ("10:40", "11:20"), ("14:00", "14:40"), ("14:50", "15:30")]
        var lessons: [Lesson] = []
        for day in Weekday.allCases {
            for period in 1...6 {
                let s = subjects[(day.rawValue + period) % subjects.count]
                lessons.append(Lesson(weekday: day, period: period, subject: s.0, teacher: s.1,
                                      room: s.0 == "体育" ? "操场" : "三（2）班教室",
                                      start: times[period - 1].0, end: times[period - 1].1))
            }
        }
        let now = Date()
        return AppSnapshot(
            user: keepUser,
            students: students,
            lessons: lessons,
            notices: [
                Notice(title: "本周五家长开放日", body: "欢迎家长走进课堂，观摩语文、数学两节课，请提前在云班留言报名，入校请带身份证件。",
                       author: "李老师", date: now, isPinned: true, isFullscreenPoster: true, category: "通知"),
                Notice(title: "每日一诗 · 《望庐山瀑布》", body: "日照香炉生紫烟，遥看瀑布挂前川。飞流直下三千尺，疑是银河落九天。",
                       author: "李老师", date: now.addingTimeInterval(-86400), isPinned: false, isFullscreenPoster: false, category: "海报"),
                Notice(title: "运动会报名开始", body: "校运会下月举行，每人限报两项，请在周三前告诉体育委员。",
                       author: "刘老师", date: now.addingTimeInterval(-172800), isPinned: false, isFullscreenPoster: false, category: "活动")
            ],
            leaves: [
                LeaveRequest(studentName: "何欣怡", type: "病假", reason: "发烧就医，医生建议休息一天",
                             start: now, end: now.addingTimeInterval(86400), applicant: "何欣怡妈妈",
                             status: .pending, createdAt: now.addingTimeInterval(-3600)),
                LeaveRequest(studentName: "陈思远", type: "事假", reason: "参加市级绘画比赛",
                             start: now.addingTimeInterval(172800), end: now.addingTimeInterval(259200),
                             applicant: "陈思远爸爸", status: .approved, createdAt: now.addingTimeInterval(-86400))
            ],
            conversations: [
                Conversation(title: "王小明家长", subtitle: "家校留言", symbol: "person.2.fill", unread: 1, messages: [
                    ChatMessage(sender: "王小明家长", text: "老师，小明今天的数学作业完成了吗？", date: now.addingTimeInterval(-7200), isMine: false),
                    ChatMessage(sender: "李老师", text: "完成了，口算全对，进步很大！", date: now.addingTimeInterval(-7000), isMine: true),
                    ChatMessage(sender: "王小明家长", text: "太好了，谢谢老师！晚上我们再一起复习古诗。", date: now.addingTimeInterval(-1800), isMine: false)
                ]),
                Conversation(title: "三（2）班家长群", subtitle: "班级群聊", symbol: "person.3.fill", unread: 3, messages: [
                    ChatMessage(sender: "李老师", text: "明天下午班会，请孩子们带一本喜欢的书分享。", date: now.addingTimeInterval(-10800), isMine: true),
                    ChatMessage(sender: "李小红妈妈", text: "收到，谢谢老师提醒。", date: now.addingTimeInterval(-9000), isMine: false)
                ]),
                Conversation(title: "何欣怡家长", subtitle: "请假沟通", symbol: "cross.case.fill", unread: 0, messages: [
                    ChatMessage(sender: "何欣怡妈妈", text: "老师，欣怡发烧了，今天请假一天。", date: now.addingTimeInterval(-3600), isMine: false)
                ])
            ],
            album: [
                AlbumItem(title: "科学实验课", caption: "观察植物的生长", date: now, symbol: "leaf.fill", hue: 0.36, imageData: nil),
                AlbumItem(title: "班级运动会", caption: "接力赛冠军！", date: now.addingTimeInterval(-86400), symbol: "figure.run", hue: 0.07, imageData: nil),
                AlbumItem(title: "优秀作业展", caption: "本周优秀作业墙", date: now.addingTimeInterval(-172800), symbol: "doc.text.fill", hue: 0.58, imageData: nil),
                AlbumItem(title: "美术作品", caption: "我眼中的春天", date: now.addingTimeInterval(-259200), symbol: "paintpalette.fill", hue: 0.85, imageData: nil),
                AlbumItem(title: "读书分享会", caption: "好书推荐", date: now.addingTimeInterval(-345600), symbol: "book.fill", hue: 0.13, imageData: nil),
                AlbumItem(title: "劳动实践", caption: "班级小菜园", date: now.addingTimeInterval(-432000), symbol: "carrot.fill", hue: 0.28, imageData: nil)
            ],
            evaluations: [
                EvaluationRecord(studentName: "王小明", delta: 2, reason: "口算全对", teacher: "王老师", date: now.addingTimeInterval(-3600)),
                EvaluationRecord(studentName: "李小红", delta: 3, reason: "朗读有感情", teacher: "李老师", date: now.addingTimeInterval(-7200)),
                EvaluationRecord(studentName: "张子涵", delta: -1, reason: "忘带作业本", teacher: "李老师", date: now.addingTimeInterval(-86400))
            ],
            duties: Weekday.allCases.enumerated().map { i, day in
                DutyAssignment(weekday: day,
                               students: [names[i * 3 % names.count], names[(i * 3 + 1) % names.count], names[(i * 3 + 2) % names.count]],
                               task: "擦黑板、扫地、整理图书角", done: day.rawValue < Weekday.today.rawValue)
            },
            devices: [
                ClassDevice(name: "三（2）班云班牌", location: "教学楼 3F 教室门口", isOnline: true,
                            isPoweredOn: true, posterMode: false, volume: 0.6, brightness: 0.8, firmware: "v3.2.1"),
                ClassDevice(name: "三（2）班智慧黑板", location: "教学楼 3F 教室内", isOnline: true,
                            isPoweredOn: true, posterMode: false, volume: 0.5, brightness: 0.9, firmware: "v5.0.4")
            ],
            classMotto: "向阳而生，逐光而行",
            notificationsEnabled: true
        )
    }
}
