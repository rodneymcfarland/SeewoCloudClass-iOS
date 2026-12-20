import SwiftUI

enum Theme {
    static let primary = Color(red: 0.02, green: 0.45, blue: 0.95)
    static let accent = Color(red: 0.0, green: 0.78, blue: 0.55)
    static let gradient = LinearGradient(colors: [primary, accent], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let cardBG = Color(.secondarySystemGroupedBackground)
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Theme.cardBG, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

struct SectionTitle: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil
    var body: some View {
        HStack {
            Text(title).font(.headline)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action).font(.subheadline)
            }
        }
    }
}

struct StatusPill: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text).font(.caption.bold())
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(color.opacity(0.15), in: Capsule())
            .foregroundStyle(color)
    }
}

func attendanceColor(_ s: AttendanceStatus) -> Color {
    switch s { case .present: return .green; case .late: return .orange; case .absent: return .red; case .leave: return .purple }
}
func leaveColor(_ s: LeaveStatus) -> Color {
    switch s { case .pending: return .orange; case .approved: return .green; case .rejected: return .red }
}

struct AvatarView: View {
    let name: String
    var size: CGFloat = 44
    var body: some View {
        ZStack {
            Circle().fill(Theme.gradient)
            Text(String(name.prefix(1))).font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct QuickAction: Identifiable {
    let id = UUID()
    let title: String
    let symbol: String
    let color: Color
}

struct EmptyHint: View {
    let symbol: String
    let text: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 36)).foregroundStyle(.secondary)
            Text(text).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 36)
    }
}
