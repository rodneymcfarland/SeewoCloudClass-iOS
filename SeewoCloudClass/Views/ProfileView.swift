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
                    Button { showResetConfirm = true } label: {
                        Label("恢复演示数据", systemImage: "arrow.counterclockwise")
                    }
                }

                Section("关于") {
                    LabeledContent("应用", value: "希沃云班（iOS 本地版）")
                    LabeledContent("版本", value: "1.0.0")
                    Text("本工程为 SwiftUI 原生实现，包含考勤、请假、通知海报、家校留言、相册、综合评价、值日与班牌设备管控。全部数据保存在本机。")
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

