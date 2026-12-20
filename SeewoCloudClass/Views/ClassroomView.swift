import SwiftUI

struct ClassroomView: View {
    @EnvironmentObject var store: AppStore
    @State private var mottoDraft = ""
    @State private var editingMotto = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "flag.fill").foregroundStyle(Theme.primary)
                            Text(store.user?.className ?? "班级").font(.headline)
                            Spacer()
                            Text("\(store.students.count) 名学生").foregroundStyle(.secondary).font(.subheadline)
                        }
                        Text("班训：\(store.classMotto)").font(.subheadline).foregroundStyle(.secondary)
                        if store.isTeacher {
                            Button("编辑班训") { mottoDraft = store.classMotto; editingMotto = true }
                                .font(.subheadline)
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section("班级管理") {
                    navRow("考勤打卡", "checkmark.seal.fill", .green) { AttendanceView() }
                    navRow("请假审批", "doc.badge.clock.fill", .orange) { LeaveView() }
                    navRow("综合评价", "star.fill", .yellow) { EvaluationView() }
                    navRow("值日安排", "sparkles", .teal) { DutyView() }
                    navRow("通知与海报", "megaphone.fill", .blue) { NoticesView() }
                    navRow("班级相册", "photo.on.rectangle.angled", .pink) { AlbumView() }
                    navRow("班牌与黑板设备", "display", .indigo) { DevicesView() }
                }
                Section("班级成员") {
                    ForEach(store.students) { s in
                        NavigationLink { StudentDetailView(studentID: s.id) } label: {
                            HStack(spacing: 12) {
                                AvatarView(name: s.name, size: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(s.number). \(s.name)")
                                    Text("目标：\(s.goal)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                }
                                Spacer()
                                Text("\(s.points) 分").font(.subheadline).foregroundStyle(Theme.primary)
                                StatusPill(text: s.attendance.rawValue, color: attendanceColor(s.attendance))
                            }
                        }
                    }
                }
            }
            .navigationTitle("班级")
            .alert("编辑班训", isPresented: $editingMotto) {
                TextField("班训", text: $mottoDraft)
                Button("取消", role: .cancel) {}
                Button("保存") { if !mottoDraft.isEmpty { store.classMotto = mottoDraft } }
            }
        }
    }

    private func navRow<D: View>(_ title: String, _ symbol: String, _ color: Color,
                                 @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink { destination() } label: {
            Label {
                Text(title)
            } icon: {
                Image(systemName: symbol).foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

struct StudentDetailView: View {
    @EnvironmentObject var store: AppStore
    let studentID: UUID
    @State private var goalDraft = ""
    @State private var editingGoal = false

    private var student: Student? { store.students.first { $0.id == studentID } }

    var body: some View {
        List {
            if let s = student {
                Section {
                    HStack(spacing: 14) {
                        AvatarView(name: s.name, size: 60)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(s.name).font(.title3.bold())
                            Text("\(store.user?.className ?? "") · 学号 \(s.number) · \(s.gender)")
                                .font(.subheadline).foregroundStyle(.secondary)
                            StatusPill(text: "今日\(s.attendance.rawValue)", color: attendanceColor(s.attendance))
                        }
                    }
                    .padding(.vertical, 4)
                }
                Section("学期目标") {
                    Text(s.goal)
                    Button("修改目标（将展示在云班牌）") { goalDraft = s.goal; editingGoal = true }
                }
                Section("家长信息") {
                    LabeledContent("监护人", value: s.guardian)
                    LabeledContent("联系电话", value: s.guardianPhone)
                    LabeledContent("综合积分", value: "\(s.points) 分")
                }
                Section("评价记录") {
                    let records = store.evaluations.filter { $0.studentName == s.name }
                    if records.isEmpty { Text("暂无记录").foregroundStyle(.secondary) }
                    ForEach(records) { e in
                        HStack {
                            Text(e.reason)
                            Spacer()
                            Text(e.delta > 0 ? "+\(e.delta)" : "\(e.delta)")
                                .foregroundStyle(e.delta > 0 ? .green : .red).bold()
                        }
                    }
                }
            } else {
                EmptyHint(symbol: "person.slash", text: "学生不存在")
            }
        }
        .navigationTitle(student?.name ?? "学生详情")
        .navigationBarTitleDisplayMode(.inline)
        .alert("修改学期目标", isPresented: $editingGoal) {
            TextField("目标", text: $goalDraft)
            Button("取消", role: .cancel) {}
            Button("保存") {
                if let s = student, !goalDraft.isEmpty { store.updateGoal(student: s, goal: goalDraft) }
            }
        }
    }
}

// MARK: - Duty

struct DutyView: View {
    @EnvironmentObject var store: AppStore
    var body: some View {
        List {
            ForEach(store.duties.sorted { $0.weekday.rawValue < $1.weekday.rawValue }) { duty in
                HStack(spacing: 12) {
                    Text(duty.weekday.title).font(.headline).frame(width: 44)
                        .foregroundStyle(duty.weekday == Weekday.today ? Theme.primary : .primary)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(duty.students.joined(separator: "、")).font(.subheadline.bold())
                        Text(duty.task).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button { store.toggleDuty(duty) } label: {
                        Image(systemName: duty.done ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(duty.done ? .green : .secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("值日安排")
    }
}

// MARK: - Devices

struct DevicesView: View {
    @EnvironmentObject var store: AppStore
    @State private var confirmRestart: ClassDevice?

    var body: some View {
        List {
            ForEach(store.devices) { device in
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "display").font(.title2).foregroundStyle(.white)
                                .frame(width: 52, height: 52)
                                .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 14))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(device.name).font(.headline)
                                Text("\(device.location) · 固件 \(device.firmware)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            StatusPill(text: device.isOnline ? "在线" : "离线",
                                       color: device.isOnline ? .green : .red)
                        }
                        Toggle("设备电源", isOn: binding(device, \.isPoweredOn))
                        Toggle("海报霸屏模式", isOn: binding(device, \.posterMode))
                        VStack(alignment: .leading) {
                            Text("音量 \(Int(device.volume * 100))%").font(.subheadline)
                            Slider(value: binding(device, \.volume), in: 0...1)
                        }
                        VStack(alignment: .leading) {
                            Text("亮度 \(Int(device.brightness * 100))%").font(.subheadline)
                            Slider(value: binding(device, \.brightness), in: 0.1...1)
                        }
                        Button("远程重启设备", role: .destructive) { confirmRestart = device }
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("班牌设备管控")
        .alert("确认重启？", isPresented: Binding(get: { confirmRestart != nil },
                                              set: { if !$0 { confirmRestart = nil } })) {
            Button("取消", role: .cancel) { confirmRestart = nil }
            Button("重启", role: .destructive) { confirmRestart = nil }
        } message: {
            Text("将向「\(confirmRestart?.name ?? "")」发送重启指令（演示版不实际下发）。")
        }
    }

    private func binding(_ device: ClassDevice, _ keyPath: WritableKeyPath<ClassDevice, Bool>) -> Binding<Bool> {
        Binding(get: { store.devices.first { $0.id == device.id }?[keyPath: keyPath] ?? false },
                set: { v in var d = device; d[keyPath: keyPath] = v; store.updateDevice(d) })
    }
    private func binding(_ device: ClassDevice, _ keyPath: WritableKeyPath<ClassDevice, Double>) -> Binding<Double> {
        Binding(get: { store.devices.first { $0.id == device.id }?[keyPath: keyPath] ?? 0 },
                set: { v in var d = device; d[keyPath: keyPath] = v; store.updateDevice(d) })
    }
}
