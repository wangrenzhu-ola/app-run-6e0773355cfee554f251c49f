import SwiftUI

struct ActionListView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if let message = store.lastMessage {
                    StatusBanner(message: message)
                }

                if !store.unresolvedRevisionCandidates.isEmpty {
                    RevisionAlertCard(candidates: store.unresolvedRevisionCandidates)
                }

                if store.currentCards.isEmpty {
                    ActionEmptyState()
                } else {
                    ForEach(store.currentCards) { card in
                        NavigationLink(destination: ActionDetailView(cardID: card.id)) {
                            ActionCardRow(card: card)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
            .padding(20)
        }
        .background(RelayTheme.paper.opacity(0.45).ignoresSafeArea())
        .navigationTitle("接力清单")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                NavigationLink(destination: ImportNoticeView()) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("导入校讯或手动建卡")
            }
        }
    }
}

private struct ActionEmptyState: View {
    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(RelayTheme.leaf.opacity(0.12))
                    .frame(width: 112, height: 112)
                Image(systemName: "doc.text.viewfinder")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundColor(RelayTheme.leaf)
            }
            Text("把下一条校讯接稳")
                .font(.system(.title2, design: .rounded).weight(.bold))
            Text("选择截图在本地识别，或粘贴文字、完全手动建卡。校讯接力不会后台读取微信、学校或班级数据。")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink("导入第一条校讯", destination: ImportNoticeView())
                .font(.headline)
                .foregroundColor(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 12)
                .background(RelayTheme.accent)
                .clipShape(Capsule())
            Text("图片默认留在设备上 · 云处理逐次同意")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 56)
        .relayCard()
    }
}

private struct ActionCardRow: View {
    let card: ActionCard

    private var dateText: String {
        guard let date = card.dueDate else { return "未设置截止时间" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 E HH:mm"
        return formatter.string(from: date)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(spacing: 4) {
                Circle()
                    .fill(card.status == .completed ? RelayTheme.leaf : RelayTheme.accent)
                    .frame(width: 12, height: 12)
                Rectangle()
                    .fill(Color.secondary.opacity(0.2))
                    .frame(width: 1, height: 54)
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(card.childName)
                        .font(.caption.weight(.bold))
                        .foregroundColor(RelayTheme.leaf)
                    Spacer()
                    Text(card.responsibilityState.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Text(card.title)
                    .font(.system(.headline, design: .rounded))
                    .foregroundColor(RelayTheme.ink)
                    .multilineTextAlignment(.leading)
                Label(dateText, systemImage: "clock")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Label(card.assignee, systemImage: "person")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .relayCard()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(card.childName)，\(card.title)，责任人\(card.assignee)，\(dateText)")
    }
}

private struct RevisionAlertCard: View {
    let candidates: [RevisionCandidate]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("发现 \(candidates.count) 条待裁决变更", systemImage: "arrow.left.arrow.right")
                .font(.headline)
                .foregroundColor(RelayTheme.warning)
            Text("新校讯不会覆盖旧行动。请并排核对来源后选择保留、合并或替换。")
                .font(.subheadline)
                .foregroundColor(.secondary)
            ForEach(candidates) { candidate in
                NavigationLink(
                    "核对：\(candidate.reasons.joined(separator: "、"))",
                    destination: RevisionComparisonView(candidate: candidate)
                )
            }
        }
        .relayCard()
    }
}

private struct StatusBanner: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "checkmark.seal")
            .font(.footnote)
            .foregroundColor(RelayTheme.leaf)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RelayTheme.leaf.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

