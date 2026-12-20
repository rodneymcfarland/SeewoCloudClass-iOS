import SwiftUI

struct NoticesView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false

    var body: some View {
        List {
            ForEach(store.sortedNotices) { notice in
                NavigationLink { NoticeDetailView(notice: notice) } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            StatusPill(text: notice.category, color: Theme.primary)
                            if notice.isPinned { StatusPill(text: "置顶", color: .red) }
                            if notice.isFullscreenPoster { StatusPill(text: "班牌霸屏", color: .purple) }
                        }
                        Text(notice.title).font(.headline)
                        Text(notice.body).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                        Text("\(notice.author) · \(Fmt.dateTime(notice.date))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                .swipeActions {
                    if store.isTeacher {
                        Button(role: .destructive) { store.deleteNotice(notice) } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .navigationTitle("通知与海报")
        .toolbar {
            if store.isTeacher {
                Button { showAdd = true } label: { Image(systemName: "square.and.pencil") }
            }
        }
        .sheet(isPresented: $showAdd) { AddNoticeView() }
    }
}

struct NoticeDetailView: View {
    let notice: Notice
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if notice.isFullscreenPoster {
                    VStack(spacing: 10) {
                        Image(systemName: "megaphone.fill").font(.largeTitle)
                        Text(notice.title).font(.title2.bold()).multilineTextAlignment(.center)
                        Text("正在班级云班牌全屏展示").font(.footnote).opacity(0.9)
                    }
                    .foregroundStyle(.white).frame(maxWidth: .infinity).padding(28)
                    .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 22))
                }
                Text(notice.title).font(.title3.bold())
                Text("\(notice.author) · \(Fmt.dateTime(notice.date)) · \(notice.category)")
                    .font(.subheadline).foregroundStyle(.secondary)
                Divider()
                Text(notice.body).font(.body).lineSpacing(6)
            }
            .padding(18)
        }
        .navigationTitle("通知详情")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AddNoticeView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var title = ""
    @State private var body_ = ""
    @State private var category = "通知"
    @State private var pinned = false
    @State private var poster = false

    var body: some View {
        NavigationStack {
            Form {
                Section("内容") {
                    TextField("标题", text: $title)
                    TextField("正文", text: $body_, axis: .vertical).lineLimit(4...10)
                    Picker("分类", selection: $category) {
                        ForEach(["通知", "海报", "活动", "表扬"], id: \.self) { Text($0).tag($0) }
                    }
                }
                Section("发布到云班牌") {
                    Toggle("置顶显示", isOn: $pinned)
                    Toggle("全屏霸屏海报", isOn: $poster)
                }
            }
            .navigationTitle("发布通知")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("发布") {
                        store.publishNotice(title: title.isEmpty ? "班级通知" : title,
                                            body: body_, category: category, pinned: pinned, poster: poster)
                        dismiss()
                    }
                }
            }
        }
    }
}
