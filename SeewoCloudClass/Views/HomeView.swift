import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: AppStore
    @Binding var tab: AppTab

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerCard
                    quickActions
                    if !store.pendingLeaves.isEmpty && store.isTeacher { pendingCard }
                    todayCard
                    noticesCard
                    leaderboardCard
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("希沃云班")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { tab = .messages } label: {
                        Image(systemName: "bell.fill")
                            .overlay(alignment: .topTrailing) {
                                if store.unreadCount > 0 {
                                    Circle().fill(.red).frame(width: 9, height: 9).offset(x: 4, y: -4)
                                }
                            }
                    }
                }
            }
        }
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(store.user?.school ?? "") · \(store.user?.className ?? "")")
                        .font(.subheadline).opacity(0.9)
                    Text(store.classMotto).font(.title3.bold())
                    Text("\(Fmt.date(Date())) · \(Weekday.today.title)").font(.footnote).opacity(0.9)
                }
                Spacer()
                Image(systemName: "cloud.sun.fill").font(.system(size: 44))
            }
            HStack(spacing: 12) {
                stat("应到", "\(store.students.count)")
                stat("实到", "\(store.presentCount)")
                stat("请假", "\(store.students.filter { $0.attendance == .leave }.count)")
                stat("班牌", store.devices.first?.isOnline == true ? "在线" : "离线")
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline)
            Text(label).font(.caption).opacity(0.9)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 8)
        .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
    }

    private var quickActions: some View {
        let actions: [(String, String, Color, AnyView)] = [
            ("考勤打卡", "checkmark.seal.fill", .green, AnyView(AttendanceView())),
            ("请假审批", "doc.badge.clock.fill", .orange, AnyView(LeaveView())),
            ("通知海报", "megaphone.fill", .blue, AnyView(NoticesView())),
            ("班级相册", "photo.on.rectangle.angled", .pink, AnyView(AlbumView())),
            ("综合评价", "star.fill", .yellow, AnyView(EvaluationView())),
            ("值日安排", "sparkles", .teal, AnyView(DutyView())),
            ("班牌设备", "display", .indigo, AnyView(DevicesView())),
            ("家校留言", "message.fill", .purple, AnyView(MessagesView()))
        ]
        return Card {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 18) {
                ForEach(actions, id: \.0) { a in
                    NavigationLink { a.3 } label: {
                        VStack(spacing: 7) {
                            Image(systemName: a.1).font(.title3).foregroundStyle(.white)
                                .frame(width: 50, height: 50)
                                .background(a.2.gradient, in: RoundedRectangle(cornerRadius: 15))
                            Text(a.0).font(.caption)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var pendingCard: some View {
        NavigationLink { LeaveView() } label: {
            Card {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange).font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(store.pendingLeaves.count) 条请假待审批").font(.headline)
                        Text(store.pendingLeaves.map(\.studentName).joined(separator: "、"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var todayCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "今日课程", actionTitle: "全部课表") { tab = .schedule }
                ForEach(store.lessons(on: Weekday.today).prefix(4)) { lesson in
                    HStack(spacing: 12) {
                        Text("\(lesson.period)").font(.headline).frame(width: 30, height: 30)
                            .background(Theme.primary.opacity(0.12), in: Circle()).foregroundStyle(Theme.primary)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(lesson.subject).font(.subheadline.bold())
                            Text("\(lesson.start)–\(lesson.end) · \(lesson.teacher) · \(lesson.room)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
        }
    }

    private var noticesCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "班级通知")
                ForEach(store.sortedNotices.prefix(3)) { notice in
                    NavigationLink { NoticeDetailView(notice: notice) } label: {
                        HStack(spacing: 10) {
                            if notice.isPinned { StatusPill(text: "置顶", color: .red) }
                            if notice.isFullscreenPoster { StatusPill(text: "霸屏", color: .purple) }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(notice.title).font(.subheadline.bold()).lineLimit(1)
                                Text("\(notice.author) · \(Fmt.dateTime(notice.date))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var leaderboardCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "本周之星 · 积分榜")
                ForEach(Array(store.leaderboard.prefix(3).enumerated()), id: \.element.id) { i, s in
                    HStack(spacing: 12) {
                        Text(["🥇", "🥈", "🥉"][i])
                        AvatarView(name: s.name, size: 36)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(s.name).font(.subheadline.bold())
                            Text(s.goal).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text("\(s.points) 分").font(.subheadline.bold()).foregroundStyle(Theme.primary)
                    }
                }
            }
        }
    }
}
