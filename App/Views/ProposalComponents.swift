import SwiftUI

struct ProposalComposerSection: View {
    @Binding var childName: String
    @Binding var title: String
    @Binding var assignee: String
    @Binding var hasDueDate: Bool
    @Binding var dueDate: Date
    let caregivers: [String]
    let isRequestingAI: Bool
    let onManual: () -> Void
    let onAI: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("建立行动提议", systemImage: "arrow.triangle.branch")
                .font(.headline)
            TextField("孩子称呼（必填）", text: $childName)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            TextField("事项标题（手动建卡可填）", text: $title)
                .textFieldStyle(RoundedBorderTextFieldStyle())
            Picker("责任人", selection: $assignee) {
                ForEach(caregivers, id: \.self) { Text($0).tag($0) }
            }
            Toggle("设置截止时间", isOn: $hasDueDate)
            if hasDueDate {
                DatePicker("截止时间", selection: $dueDate)
            }
            HStack(spacing: 12) {
                Button("手动建卡", action: onManual)
                    .buttonStyle(RelaysSecondaryButtonStyle())
                Button(isRequestingAI ? "正在提议…" : "Kimi 提议", action: onAI)
                    .buttonStyle(RelaysPrimaryButtonStyle())
                    .disabled(isRequestingAI)
            }
            Text("两条路径都会进入可编辑预览；此处不会写入系统日历或提醒。")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .relayCard()
    }
}

struct ProposalReviewSection: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("待您确认", systemImage: "person.crop.circle.badge.questionmark")
                .font(.headline)
            ForEach(store.proposedCards) { card in
                NavigationLink(destination: ProposalEditorView(card: card)) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(card.title).font(.body.weight(.semibold))
                            Text("\(card.childName) · \(card.assignee)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .padding(.vertical, 5)
                }
            }
        }
        .relayCard()
    }
}

struct RelaysPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(RelayTheme.accent.opacity(configuration.isPressed ? 0.75 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct RelaysSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundColor(RelayTheme.ink)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(RelayTheme.paper.opacity(configuration.isPressed ? 0.6 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
