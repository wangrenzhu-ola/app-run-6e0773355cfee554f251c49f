import SwiftUI

struct RevisionComparisonView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    let candidate: RevisionCandidate

    private var oldCard: ActionCard? {
        store.snapshot.cards.first(where: { $0.id == candidate.existingCardID })
    }

    private var newCard: ActionCard? {
        store.snapshot.cards.first(where: { $0.id == candidate.proposedCardID })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("新校讯不会自动覆盖旧行动")
                    .font(.system(.title2, design: .rounded).weight(.bold))
                Text(candidate.reasons.joined(separator: "、"))
                    .foregroundColor(RelayTheme.warning)

                if let oldCard, let newCard {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 12) {
                            RevisionColumn(title: "当前版本", card: oldCard, tone: RelayTheme.leaf)
                            RevisionColumn(title: "新提议", card: newCard, tone: RelayTheme.accent)
                        }
                    }

                    VStack(spacing: 10) {
                        ResolutionButton(
                            title: "保留两条",
                            subtitle: "两条都标为当前有效，并建立修订关系",
                            action: { resolve(.keepBoth) }
                        )
                        ResolutionButton(
                            title: "合并到当前版本",
                            subtitle: "合并来源与准备要求，保留一张当前卡",
                            action: { resolve(.merge) }
                        )
                        ResolutionButton(
                            title: "用新版本替换",
                            subtitle: "旧卡标为已被修订，新卡成为当前有效",
                            action: { resolve(.replace) }
                        )
                    }
                } else {
                    Text("相关行动卡已变化，请返回清单刷新。")
                        .foregroundColor(.secondary)
                }
            }
            .padding(20)
        }
        .background(RelayTheme.paper.opacity(0.45).ignoresSafeArea())
        .navigationTitle("核对变更")
    }

    private func resolve(_ resolution: RevisionResolution) {
        store.resolve(candidate, resolution: resolution)
        presentationMode.wrappedValue.dismiss()
    }
}

private struct RevisionColumn: View {
    @EnvironmentObject private var store: AppStore
    let title: String
    let card: ActionCard
    let tone: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundColor(tone)
            Text(card.title)
                .font(.headline)
            LabeledRow(label: "截止", value: formattedDate)
            LabeledRow(label: "责任人", value: card.assignee)
            if !card.items.isEmpty {
                LabeledRow(label: "准备", value: card.items.joined(separator: "、"))
            }
            Divider()
            ForEach(card.sourceIDs, id: \.self) { sourceID in
                if let source = store.source(for: sourceID) {
                    Text(source.editableText)
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(width: 250, alignment: .leading)
        .padding(16)
        .background(tone.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: RelayTheme.cardRadius)
                .stroke(tone.opacity(0.35))
        )
        .clipShape(RoundedRectangle(cornerRadius: RelayTheme.cardRadius))
    }

    private var formattedDate: String {
        guard let date = card.dueDate else { return "未指定" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

private struct ResolutionButton: View {
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.body.weight(.semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

private struct LabeledRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label).font(.caption).foregroundColor(.secondary)
            Spacer()
            Text(value).font(.caption).multilineTextAlignment(.trailing)
        }
    }
}

