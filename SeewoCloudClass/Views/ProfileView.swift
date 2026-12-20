import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var store: AppStore
    @State private var serverDraft = ""
    @State private var showResetConfirm = false
    @State private var showLogoutConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        AvatarView(name: store.user?.name ?? "我", size: 62)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(store.user?.name ?? "").font(.title3.bold())
                            Text("\(store.user?.role.rawValue ?? "") · \(store.user?.school ?? "") \(store.user?.className ?? "")")
                                .font(.subheadline).foregroundStyle(.secondary)
                            Text(store.user?.phone ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("切换身份（演示）") {
                    ForEach(UserRole.allCases) { role in
                        Button {
                            store.login(name: "", role: role, phone: store.user?.phone ?? "13800000000")
                        } label: {
                            HStack {
                                Label("我是\(role.rawValue)", systemImage: role.icon)
                                Spacer()
                                if store.user?.role == role {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.primary)
                                }
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }

                Section("设置") {
                    Toggle("消息通知", isOn: $store.notificationsEnabled)
                    NavigationLink { ServerSettingsView() } label: {
                        Label("服务器设置", systemImage: "server.rack")
                    }
                    Button { showResetConfirm = true } label: {
                        Label("恢复演示数据", systemImage: "arrow.counterclockwise")
                    }
                }

                Section("关于") {
                    LabeledContent("应用", value: "希沃云班（iOS 演示版）")
                    LabeledContent("版本", value: "1.0.0")
                    Text("本工程为 SwiftUI 原生实现，包含考勤、请假、通知海报、家校留言、相册、综合评价、值日与班牌设备管控。接入希沃官方服务需学校/合作方授权接口。")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section {
                    Button("退出登录", role: .destructive) { showLogoutConfirm = true }
                        .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("我的")
            .alert("恢复演示数据？", isPresented: $showResetConfirm) {
                Button("取消", role: .cancel) {}
                Button("恢复", role: .destructive) { store.resetDemoData() }
            } message: { Text("当前本地修改将被演示数据覆盖。") }
            .alert("退出登录？", isPresented: $showLogoutConfirm) {
                Button("取消", role: .cancel) {}
                Button("退出", role: .destructive) { store.logout() }
            }
        }
    }
}

struct ServerSettingsView: View {
    @EnvironmentObject var store: AppStore
    @State private var draft = ""
    @State private var saved = false

    var body: some View {
        Form {
            Section("后端同步") {
                Toggle("启用后端同步", isOn: $store.useBackend)
                TextField("http://127.0.0.1:8080", text: $draft)
                    .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                Button("保存地址") { store.apiBaseURL = draft; saved = true }
                    .disabled(draft.isEmpty)
                Text("启用后请退出登录再重新登录，即可从后端拉取数据，之后的增删改会自动同步。模拟器用 http://127.0.0.1:8080；真机请填电脑/服务器的局域网或公网地址，如 http://192.168.1.10:8080。后端启动方式见工程 Backend/README 说明。")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("连接") {
                Button("测试连接") { store.testConnection() }
                Button("立即同步（拉取最新数据）") { store.syncNow() }
                    .disabled(!store.useBackend || store.authToken == nil)
                if !store.syncMessage.isEmpty {
                    Text(store.syncMessage).font(.footnote).foregroundStyle(.secondary)
                }
                LabeledContent("登录令牌", value: store.authToken == nil ? "未登录后端" : "已获取")
            }
        }
        .navigationTitle("服务器设置")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { draft = store.apiBaseURL }
        .alert("已保存", isPresented: $saved) { Button("好", role: .cancel) {} }
    }
}
