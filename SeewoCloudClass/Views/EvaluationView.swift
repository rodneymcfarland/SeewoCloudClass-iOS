import SwiftUI

struct EvaluationView: View {
    @EnvironmentObject var store: AppStore
    @State private var target: Student?
    @State private var delta = 1
    @State private var reason = "表现优秀"

    private let praise = ["积极举手", "作业优秀", "帮助同学", "朗读出色", "劳动积极"]
    private let remind = ["忘带作业", "上课走神", "迟到", "未交作业"]

    var body: some View {
        List {
            Section("积分排行榜") {
                ForEach(Array(store.leaderboard.enumerated()), id: \.element.id) { i, s in
                    HStack(spacing: 12) {
                        Text("\(i + 1)").font(.headline).frame(width: 26)
                            .foregroundStyle(i < 3 ? .orange : .secondary)
                        AvatarView(name: s.name, size: 38)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(s.name).font(.subheadline.bold())
                            Text("目标：\(s.goal)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Text("\(s.points) 分").font(.headline).foregroundStyle(Theme.primary)
                        if store.isTeacher {
                            Button { target = s } label: { Image(systemName: "plus.circle.fill").font(.title3) }
                                .buttonStyle(.plain).foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
            Section("最近评价（同步班级优化大师）") {
                ForEach(store.evaluations) { e in
                    HStack(spacing: 12) {
                        Text(e.delta > 0 ? "+\(e.delta)" : "\(e.delta)")
                            .font(.headline)
                            .foregroundStyle(e.delta > 0 ? .green : .red)
                            .frame(width: 42)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(e.studentName) · \(e.reason)").font(.subheadline)
                            Text("\(e.teacher) · \(Fmt.dateTime(e.date))").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if store.evaluations.isEmpty { EmptyHint(symbol: "star", text: "暂无评价记录") }
            }
        }
        .navigationTitle("综合评价")
        .sheet(item: $target) { student in
            NavigationStack {
                Form {
                    Section("给 \(student.name) 评价") {
                        Stepper("分值：\(delta > 0 ? "+\(delta)" : "\(delta)")", value: $delta, in: -5...5)
                        TextField("评价原因", text: $reason)
                    }
                    Section("快捷表扬") {
                        ForEach(praise, id: \.self) { p in
                            Button(p) { reason = p; delta = abs(delta) }
                        }
                    }
                    Section("提醒改进") {
                        ForEach(remind, id: \.self) { p in
                            Button(p) { reason = p; delta = -abs(delta == 0 ? 1 : delta) }
                        }
                    }
                }
                .navigationTitle("点评学生")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { target = nil } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("提交") {
                            store.evaluate(student, delta: delta == 0 ? 1 : delta, reason: reason)
                            target = nil
                        }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}
