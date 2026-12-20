import SwiftUI

struct MessagesView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        NavigationStack {
            List(store.conversations) { conv in
                NavigationLink { ChatView(conversationID: conv.id) } label: {
                    HStack(spacing: 12) {
                        Image(systemName: conv.symbol).font(.title3).foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Theme.gradient, in: RoundedRectangle(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(conv.title).font(.headline)
                                Spacer()
                                if let last = conv.messages.last {
                                    Text(Fmt.time(last.date)).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            Text(conv.lastMessage).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                            Text(conv.subtitle).font(.caption).foregroundStyle(Theme.primary)
                        }
                        if conv.unread > 0 {
                            Text("\(conv.unread)").font(.caption.bold()).foregroundStyle(.white)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background(.red, in: Capsule())
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("家校消息")
        }
    }
}

struct ChatView: View {
    @EnvironmentObject var store: AppStore
    let conversationID: UUID
    @State private var draft = ""

    private var conversation: Conversation? { store.conversations.first { $0.id == conversationID } }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(conversation?.messages ?? []) { msg in
                            HStack {
                                if msg.isMine { Spacer(minLength: 48) }
                                VStack(alignment: msg.isMine ? .trailing : .leading, spacing: 3) {
                                    Text(msg.sender).font(.caption).foregroundStyle(.secondary)
                                    Text(msg.text)
                                        .padding(.horizontal, 13).padding(.vertical, 9)
                                        .background(msg.isMine ? Theme.primary : Theme.cardBG,
                                                    in: RoundedRectangle(cornerRadius: 16))
                                        .foregroundStyle(msg.isMine ? .white : .primary)
                                    Text(Fmt.time(msg.date)).font(.caption2).foregroundStyle(.secondary)
                                }
                                if !msg.isMine { Spacer(minLength: 48) }
                            }
                            .id(msg.id)
                        }
                    }
                    .padding(16)
                }
                .onChange(of: conversation?.messages.count) { _, _ in
                    if let last = conversation?.messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
            Divider()
            HStack(spacing: 10) {
                TextField("留言将同步到云班牌，学生刷脸可查看…", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(10)
                    .background(Theme.cardBG, in: RoundedRectangle(cornerRadius: 14))
                Button {
                    if let conv = conversation { store.sendMessage(in: conv, text: draft) }
                    draft = ""
                } label: {
                    Image(systemName: "paperplane.fill").foregroundStyle(.white)
                        .frame(width: 42, height: 42).background(Theme.gradient, in: Circle())
                }
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(12)
        }
        .navigationTitle(conversation?.title ?? "对话")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if let conv = conversation { store.markRead(conv) } }
    }
}
