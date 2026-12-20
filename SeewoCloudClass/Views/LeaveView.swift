import SwiftUI

struct LeaveView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false

    var body: some View {
        List {
            if store.leaves.isEmpty {
                EmptyHint(symbol: "doc.text", text: "暂无请假记录")
            }
            ForEach(store.leaves) { leave in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("\(leave.studentName) · \(leave.type)").font(.headline)
                        Spacer()
                        StatusPill(text: leave.status.rawValue, color: leaveColor(leave.status))
                    }
                    Text(leave.reason).font(.subheadline)
                    Label("\(Fmt.date(leave.start)) 至 \(Fmt.date(leave.end))", systemImage: "calendar")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("申请人：\(leave.applicant) · \(Fmt.dateTime(leave.createdAt))")
                        .font(.caption).foregroundStyle(.secondary)
                    if leave.status == .pending && store.isTeacher {
                        HStack(spacing: 12) {
                            Button("驳回") { store.decideLeave(leave, approved: false) }
                                .buttonStyle(.bordered).tint(.red)
                            Button("通过并生成电子假条") { store.decideLeave(leave, approved: true) }
                                .buttonStyle(.borderedProminent)
                        }
                        .padding(.top, 2)
                    }
                    if leave.status == .approved {
                        Label("电子假条已同步至班牌与门卫端", systemImage: "checkmark.shield.fill")
                            .font(.caption).foregroundStyle(.green)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("请假管理")
        .toolbar {
            Button { showAdd = true } label: { Image(systemName: "plus") }
        }
        .sheet(isPresented: $showAdd) { AddLeaveView() }
    }
}

struct AddLeaveView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var student = ""
    @State private var type = "病假"
    @State private var reason = ""
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(86400)

    var body: some View {
        NavigationStack {
            Form {
                Section("学生") {
                    Picker("学生姓名", selection: $student) {
                        Text("请选择").tag("")
                        ForEach(store.students) { s in Text(s.name).tag(s.name) }
                    }
                    Picker("请假类型", selection: $type) {
                        ForEach(["病假", "事假", "其他"], id: \.self) { Text($0).tag($0) }
                    }
                }
                Section("时间") {
                    DatePicker("开始", selection: $start, displayedComponents: .date)
                    DatePicker("结束", selection: $end, in: start..., displayedComponents: .date)
                }
                Section("事由") {
                    TextField("请填写请假原因", text: $reason, axis: .vertical).lineLimit(3...6)
                }
            }
            .navigationTitle("提交请假")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("提交") {
                        store.submitLeave(student: student.isEmpty ? (store.students.first?.name ?? "学生") : student,
                                          type: type, reason: reason.isEmpty ? "（未填写）" : reason,
                                          start: start, end: end)
                        dismiss()
                    }
                }
            }
        }
    }
}
