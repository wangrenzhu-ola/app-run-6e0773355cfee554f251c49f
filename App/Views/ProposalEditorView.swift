import SwiftUI

struct ProposalEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    @State private var draft: ActionCard
    @State private var hasDueDate: Bool
    @State private var itemText: String
    @State private var showDiscardAlert = false

    private var isProposal: Bool {
        draft.status == .proposed
    }

    init(card: ActionCard) {
        _draft = State(initialValue: card)
        _hasDueDate = State(initialValue: card.dueDate != nil)
        _itemText = State(initialValue: card.items.joined(separator: "、"))
    }

    var body: some View {
        Form {
            Section(header: Text("逐项核对")) {
                TextField("事项", text: $draft.title)
                TextField("孩子", text: $draft.childName)
                Picker("责任人", selection: $draft.assignee) {
                    ForEach(store.snapshot.caregivers, id: \.self) { caregiver in
                        Text(caregiver).tag(caregiver)
                    }
                }
                TextField("物品或准备要求（用顿号分隔）", text: $itemText)
                Toggle("包含截止时间", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker(
                        "截止时间",
                        selection: Binding(
                            get: { draft.dueDate ?? Date() },
                            set: { draft.dueDate = $0 }
                        )
                    )
                }
            }

            if let confidence = draft.confidence {
                Section(header: Text("AI 提示")) {
                    HStack {
                        Text("提议置信度")
                        Spacer()
                        Text("\(Int(confidence * 100))%")
                            .foregroundColor(.secondary)
                    }
                    Text("置信度不是事实证明，请回到来源片段核对日期、否定词与变更。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }

            Section(header: Text("来源片段")) {
                ForEach(draft.sourceIDs, id: \.self) { sourceID in
                    if let source = store.source(for: sourceID) {
                        Text(source.editableText)
                            .font(.footnote)
                    }
                }
            }

            Section(footer: Text(footerText)) {
                Button(isProposal ? "保存修改" : "保存行动修改", action: save)
                    .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if isProposal {
                    Button("确认并加入接力清单", action: confirm)
                        .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Button("删除这条提议") {
                        showDiscardAlert = true
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .navigationTitle(isProposal ? "核对提议" : "编辑行动")
        .alert(isPresented: $showDiscardAlert) {
            Alert(
                title: Text("删除提议？"),
                message: Text("来源片段会保留，便于您稍后手动建卡。"),
                primaryButton: .destructive(Text("删除")) {
                    store.discard(draft)
                    presentationMode.wrappedValue.dismiss()
                },
                secondaryButton: .cancel()
            )
        }
    }

    private var footerText: String {
        if isProposal {
            return "确认只会保存到校讯接力。写入系统日历或提醒需要在行动卡中再次确认。"
        }
        return "修改会保存到本地行动卡，并保留原有来源、修订关系与系统写入结果。"
    }

    private func save() {
        saveDraft()
        guard !isProposal else { return }
        store.lastMessage = "行动内容已更新，来源与修订轨迹保持不变。"
        presentationMode.wrappedValue.dismiss()
    }

    private func confirm() {
        saveDraft()
        store.confirm(draft)
        presentationMode.wrappedValue.dismiss()
    }

    private func saveDraft() {
        draft.items = itemText
            .split(whereSeparator: { "、,，".contains($0) })
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if !hasDueDate {
            draft.dueDate = nil
        } else if draft.dueDate == nil {
            draft.dueDate = Date()
        }
        draft.updatedAt = Date()
        store.updateCard(draft)
    }
}
