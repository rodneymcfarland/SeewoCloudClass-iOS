import SwiftUI

enum AppTab: Hashable { case home, schedule, classroom, messages, profile }

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .home

    var body: some View {
        if store.user == nil {
            LoginView()
        } else {
            TabView(selection: $tab) {
                HomeView(tab: $tab)
                    .tabItem { Label("首页", systemImage: "house.fill") }.tag(AppTab.home)
                ScheduleView()
                    .tabItem { Label("课表", systemImage: "calendar") }.tag(AppTab.schedule)
                ClassroomView()
                    .tabItem { Label("班级", systemImage: "person.3.fill") }.tag(AppTab.classroom)
                MessagesView()
                    .tabItem { Label("消息", systemImage: "message.fill") }.tag(AppTab.messages)
                    .badge(store.unreadCount)
                ProfileView()
                    .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }.tag(AppTab.profile)
            }
        }
    }
}

// MARK: - Login

struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var role: UserRole = .teacher
    @State private var name = ""
    @State private var phone = ""
    @State private var code = ""
    @State private var countdown = 0
    @State private var showError = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 26).fill(Theme.gradient).frame(width: 92, height: 92)
                        Image(systemName: "cloud.fill").font(.system(size: 42)).foregroundStyle(.white)
                    }
                    Text("希沃云班").font(.largeTitle.bold())
                    Text("连接班牌 · 家校共育 · 智慧班级").foregroundStyle(.secondary)
                }
                .padding(.top, 48)

                HStack(spacing: 10) {
                    ForEach(UserRole.allCases) { r in
                        Button {
                            role = r
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: r.icon).font(.title3)
                                Text("我是\(r.rawValue)").font(.subheadline.bold())
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(role == r ? Theme.primary.opacity(0.14) : Theme.cardBG,
                                        in: RoundedRectangle(cornerRadius: 16))
                            .overlay(RoundedRectangle(cornerRadius: 16)
                                .stroke(role == r ? Theme.primary : .clear, lineWidth: 1.5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Text(role.subtitle).font(.footnote).foregroundStyle(.secondary)

                Card {
                    VStack(spacing: 14) {
                        TextField("姓名（选填）", text: $name).textContentType(.name)
                        Divider()
                        TextField("手机号", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                        Divider()
                        HStack {
                            TextField("验证码（演示：任意4位）", text: $code).keyboardType(.numberPad)
                            Button(countdown > 0 ? "\(countdown)s" : "获取验证码") { countdown = 60 }
                                .disabled(countdown > 0).font(.subheadline)
                        }
                    }
                }

                Button {
                    if phone.count < 11 || code.count < 4 { showError = true }
                    else { store.login(name: name, role: role, phone: phone, code: code) }
                } label: {
                    Text("登录").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.white)
                }

                Button("一键体验演示账号") { store.login(name: "", role: role, phone: "13800000000") }
                    .font(.subheadline)

                if !store.syncMessage.isEmpty {
                    Text(store.syncMessage).font(.footnote)
                        .foregroundStyle(store.syncMessage.contains("失败") ? .red : Theme.primary)
                        .multilineTextAlignment(.center)
                }
                Text(store.useBackend
                     ? "已启用后端同步：登录将请求 \(store.apiBaseURL)"
                     : "当前为本地演示模式；登录后可在「我的 → 服务器设置」启用后端同步。")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(20)
        }
        .background(Color(.systemGroupedBackground))
        .onReceive(timer) { _ in if countdown > 0 { countdown -= 1 } }
        .alert("请检查输入", isPresented: $showError) { Button("好", role: .cancel) {} }
            message: { Text("请输入 11 位手机号和至少 4 位验证码，或使用一键体验。") }
    }
}
