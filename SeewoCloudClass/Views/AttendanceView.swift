import SwiftUI

struct AttendanceView: View {
    @EnvironmentObject var store: AppStore
    @State private var filter: AttendanceStatus? = nil
    @State private var query = ""

    private var filtered: [Student] {
        store.students.filter { s in
            (filter == nil || s.attendance == filter) &&
            (query.isEmpty || s.name.contains(query))
        }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    ForEach(AttendanceStatus.allCases) { status in
                        Button { filter = (filter == status ? nil : status) } label: {
                            VStack(spacing: 2) {
                                Text("\(store.students.filter { $0.attendance == status }.count)")
                                    .font(.headline)
                                Text(status.rawValue).font(.caption)
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(attendanceColor(status).opacity(filter == status ? 0.25 : 0.1),
                                        in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(attendanceColor(status))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            } header: {
                Text("\(Fmt.date(Date())) · 到校率 \(store.students.isEmpty ? 0 : store.presentCount * 100 / store.students.count)%")
            }

            Section("学生名单（点按可修改状态）") {
                ForEach(filtered) { student in
                    Menu {
                        ForEach(AttendanceStatus.allCases) { status in
                            Button { store.setAttendance(student, status) } label: {
                                Label(status.rawValue, systemImage: student.attendance == status ? "checkmark" : "circle")
                            }
                        }
                    } label: {
                        HStack(spacing: 12) {
                            AvatarView(name: student.name, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(student.number). \(student.name)").foregroundStyle(.primary)
                                Text(student.checkInTime.map { "打卡 \($0) · 班牌刷脸" } ?? "尚未打卡")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            StatusPill(text: student.attendance.rawValue, color: attendanceColor(student.attendance))
                        }
                    }
                }
                if filtered.isEmpty { EmptyHint(symbol: "person.slash", text: "没有符合条件的学生") }
            }
        }
        .navigationTitle("考勤打卡")
        .searchable(text: $query, prompt: "搜索学生姓名")
    }
}
