import SwiftUI

struct ScheduleView: View {
    @EnvironmentObject var store: AppStore
    @State private var day: Weekday = Weekday.today
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("星期", selection: $day) {
                    ForEach(Weekday.allCases) { d in Text(d.title).tag(d) }
                }
                .pickerStyle(.segmented).padding()

                List {
                    ForEach(store.lessons(on: day)) { lesson in
                        HStack(spacing: 14) {
                            VStack(spacing: 2) {
                                Text(lesson.start).font(.subheadline.bold())
                                Text(lesson.end).font(.caption).foregroundStyle(.secondary)
                            }
                            .frame(width: 52)
                            RoundedRectangle(cornerRadius: 3).fill(Theme.gradient).frame(width: 5, height: 46)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("第\(lesson.period)节 · \(lesson.subject)").font(.headline)
                                Label("\(lesson.teacher) · \(lesson.room)", systemImage: "mappin.and.ellipse")
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            if day == Weekday.today && lesson.period == 1 {
                                Spacer(); StatusPill(text: "今天", color: Theme.primary)
                            }
                        }
                        .padding(.vertical, 4)
                        .swipeActions {
                            if store.isTeacher {
                                Button(role: .destructive) { store.deleteLesson(lesson) } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("班级课表")
            .toolbar {
                if store.isTeacher {
                    Button { showAdd = true } label: { Image(systemName: "plus") }
                }
            }
            .sheet(isPresented: $showAdd) { AddLessonView(day: day) }
        }
    }
}

struct AddLessonView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let day: Weekday
    @State private var subject = ""
    @State private var teacher = ""
    @State private var room = "三（2）班教室"
    @State private var period = 1
    @State private var start = "08:00"
    @State private var end = "08:40"

    var body: some View {
        NavigationStack {
            Form {
                Section("课程信息") {
                    TextField("科目", text: $subject)
                    TextField("任课教师", text: $teacher)
                    TextField("地点", text: $room)
                    Stepper("第 \(period) 节", value: $period, in: 1...10)
                }
                Section("时间") {
                    TextField("开始（如 08:00）", text: $start)
                    TextField("结束（如 08:40）", text: $end)
                }
            }
            .navigationTitle("添加\(day.title)课程")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        store.addLesson(Lesson(weekday: day, period: period,
                                               subject: subject.isEmpty ? "自习" : subject,
                                               teacher: teacher.isEmpty ? (store.user?.name ?? "老师") : teacher,
                                               room: room, start: start, end: end))
                        dismiss()
                    }
                }
            }
        }
    }
}
