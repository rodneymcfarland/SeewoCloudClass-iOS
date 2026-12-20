import SwiftUI
import PhotosUI

struct AlbumView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAdd = false
    @State private var selected: AlbumItem?

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            if store.album.isEmpty { EmptyHint(symbol: "photo.on.rectangle", text: "相册还是空的，上传第一张班级照片吧") }
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(store.album) { item in
                    Button { selected = item } label: { AlbumTile(item: item) }
                        .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("班级相册")
        .toolbar {
            Button { showAdd = true } label: { Image(systemName: "plus") }
        }
        .sheet(isPresented: $showAdd) { AddAlbumView() }
        .sheet(item: $selected) { item in AlbumDetailView(item: item) }
    }
}

struct AlbumTile: View {
    let item: AlbumItem
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                if let data = item.imageData, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                } else {
                    LinearGradient(colors: [Color(hue: item.hue, saturation: 0.65, brightness: 0.9),
                                            Color(hue: item.hue + 0.08, saturation: 0.75, brightness: 0.7)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: item.symbol).font(.system(size: 40)).foregroundStyle(.white.opacity(0.95))
                }
            }
            .frame(height: 130).frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            Text(item.title).font(.subheadline.bold()).lineLimit(1)
            Text("\(item.caption) · \(Fmt.date(item.date))").font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(10)
        .background(Theme.cardBG, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct AlbumDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    let item: AlbumItem
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    AlbumTile(item: item)
                    Text(item.caption).font(.body)
                    Label("已同步展示到教室云班牌", systemImage: "display")
                        .font(.subheadline).foregroundStyle(Theme.primary)
                    if store.isTeacher {
                        Button(role: .destructive) { store.deleteAlbumItem(item); dismiss() } label: {
                            Label("删除这张照片", systemImage: "trash")
                        }
                    }
                }
                .padding(18)
            }
            .navigationTitle(item.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("关闭") { dismiss() } }
        }
    }
}

struct AddAlbumView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) var dismiss
    @State private var title = ""
    @State private var caption = ""
    @State private var pickerItem: PhotosPickerItem?
    @State private var imageData: Data?

    var body: some View {
        NavigationStack {
            Form {
                Section("照片") {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label(imageData == nil ? "从相册选择照片" : "已选择照片，点按更换", systemImage: "photo.badge.plus")
                    }
                    if let imageData, let ui = UIImage(data: imageData) {
                        Image(uiImage: ui).resizable().scaledToFit().frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                Section("说明") {
                    TextField("标题，如：科学实验课", text: $title)
                    TextField("一句话介绍", text: $caption)
                }
            }
            .navigationTitle("上传到班级相册")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: pickerItem) { _, newValue in
                Task {
                    if let data = try? await newValue?.loadTransferable(type: Data.self) {
                        imageData = data
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("上传") {
                        store.addAlbumItem(title: title.isEmpty ? "班级瞬间" : title,
                                           caption: caption, imageData: imageData)
                        dismiss()
                    }
                }
            }
        }
    }
}
