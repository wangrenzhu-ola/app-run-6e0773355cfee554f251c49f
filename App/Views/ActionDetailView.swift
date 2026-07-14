import SwiftUI

struct ActionDetailView: View {
    @EnvironmentObject private var store: AppStore
    @State private var showReminderConfirmation = false
    @State private var showCalendarConfirmation = false
    @State private var localError: String?

    let cardID: UUID
    private let eventKit = EventKitService()

    private var card: ActionCard? {
        store.snapshot.cards.first(where: { $0.id == cardID })
    }

    var body: some View {
        Group {
            if let card {
                Form {
                    StatusSection(card: card)
                    ResponsibilitySection(card: card)
                    SourceTrailSection(card: card)
                    SystemWriteSection(
                        card: card,
                        canWrite: store.canWriteToSystem(card),
                        onReminder: { showReminderConfirmation = true },
                        onCalendar: { showCalendarConfirmation = true }
                    )
                    if let localError {
                        Section {
                            Label(localError, systemImage: "exclamationmark.triangle")
                                .foregroundColor(RelayTheme.warning)
                        }
                    }
                }
            } else {
                Text("这张行动卡已不存在。")
                    .foregroundColor(.secondary)
            }
        }
        .navigationTitle("行动详情")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let card {
                    NavigationLink("编辑", destination: ProposalEditorView(card: card))
                }
            }
        }
        .alert(isPresented: $showReminderConfirmation) {
            Alert(
                title: Text("写入提醒事项？"),
                message: Text("仅写入这张已确认的行动卡。系统将显示权限请求，您可拒绝。"),
                primaryButton: .default(Text("确认写入"), action: writeReminder),
                secondaryButton: .cancel()
            )
        }
        .background(
            EmptyView().alert(isPresented: $showCalendarConfirmation) {
                Alert(
                    title: Text("写入日历？"),
                    message: Text("仅写入这张已确认且有日期的行动卡。"),
                    primaryButton: .default(Text("确认写入"), action: writeCalendar),
                    secondaryButton: .cancel()
                )
            }
        )
    }

    private func writeReminder() {
        guard let card else { return }
        eventKit.writeReminder(for: card) { result in
            switch result {
            case .success:
                store.markSystemWrite(.reminderWritten, for: card)
            case .failure(let error):
                localError = error.localizedDescription
                store.markSystemWrite(.failed, for: card)
            }
        }
    }

    private func writeCalendar() {
        guard let card else { return }
        eventKit.writeCalendarEvent(for: card) { result in
            switch result {
            case .success:
                store.markSystemWrite(.calendarWritten, for: card)
            case .failure(let error):
                localError = error.localizedDescription
                store.markSystemWrite(.failed, for: card)
            }
        }
    }
}

private struct StatusSection: View {
    let card: ActionCard

    var body: some View {
        Section(header: Text("当前有效要求")) {
            Text(card.title).font(.headline)
            LabeledContentCompat(label: "孩子", value: card.childName)
            LabeledContentCompat(label: "截止", value: formattedDate)
            if !card.items.isEmpty {
                LabeledContentCompat(label: "准备", value: card.items.joined(separator: "、"))
            }
            LabeledContentCompat(label: "状态", value: statusName)
        }
    }

    private var formattedDate: String {
        guard let date = card.dueDate else { return "未指定" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private var statusName: String {
        switch card.status {
        case .proposed: return "待确认"
        case .confirmed: return "已确认"
        case .completed: return "已完成"
        case .superseded: return "已被修订"
        case .cancelled: return "已取消"
        }
    }
}

private struct ResponsibilitySection: View {
    @EnvironmentObject private var store: AppStore
    let card: ActionCard

    var body: some View {
        Section(header: Text("家庭接力")) {
            Picker("当前责任人", selection: Binding(
                get: { card.assignee },
                set: { store.assign($0, to: card) }
            )) {
                ForEach(store.snapshot.caregivers, id: \.self) { Text($0).tag($0) }
            }
            Picker("责任状态", selection: Binding(
                get: { card.responsibilityState },
                set: { store.setResponsibility($0, for: card) }
            )) {
                ForEach(ResponsibilityState.allCases, id: \.self) { state in
                    Text(state.displayName).tag(state)
                }
            }
            Text("“已指派”“已查看”“已完成”由家庭成员手动记录；应用不会伪造对方已读或完成。")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
    }
}

private struct SourceTrailSection: View {
    @EnvironmentObject private var store: AppStore
    let card: ActionCard

    var body: some View {
        Section(header: Text("来源与修订轨迹")) {
            ForEach(card.sourceIDs, id: \.self) { id in
                if let source = store.source(for: id) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(source.capturedAt, style: .date)
                            .font(.caption.weight(.semibold))
                        Text(source.editableText)
                            .font(.footnote)
                    }
                }
            }
            if let revisionOf = card.revisionOf {
                RevisionOriginView(cardID: revisionOf)
            }
        }
    }
}

private struct RevisionOriginView: View {
    @EnvironmentObject private var store: AppStore
    let cardID: UUID

    private var originalCard: ActionCard? {
        store.snapshot.cards.first(where: { $0.id == cardID })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("上一版本")
                .font(.caption.weight(.semibold))
                .foregroundColor(.secondary)
            if let originalCard {
                Text(originalCard.title)
                    .font(.footnote.weight(.semibold))
                Text("状态：\(statusName(originalCard.status))")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ForEach(originalCard.sourceIDs, id: \.self) { sourceID in
                    if let source = store.source(for: sourceID) {
                        Text(source.editableText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } else {
                Text("修订自：\(cardID.uuidString.prefix(8))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }

    private func statusName(_ status: CardStatus) -> String {
        switch status {
        case .proposed: return "待确认"
        case .confirmed: return "当前有效"
        case .completed: return "已完成"
        case .superseded: return "已被修订"
        case .cancelled: return "已取消"
        }
    }
}

private struct SystemWriteSection: View {
    let card: ActionCard
    let canWrite: Bool
    let onReminder: () -> Void
    let onCalendar: () -> Void

    var body: some View {
        Section(header: Text("系统写入")) {
            LabeledContentCompat(label: "写入状态", value: writeState)
            Button("写入提醒事项", action: onReminder)
                .disabled(!canWrite)
            Button("写入日历", action: onCalendar)
                .disabled(!canWrite || card.dueDate == nil)
            if !canWrite {
                Text("只有已确认且尚未写入的行动卡可执行系统写入。")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
    }

    private var writeState: String {
        switch card.systemWriteState {
        case .notRequested: return "未写入"
        case .reminderWritten: return "已写入提醒事项"
        case .calendarWritten: return "已写入日历"
        case .failed: return "写入失败，可核对权限后重试"
        }
    }
}

private struct LabeledContentCompat: View {
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .top) {
            Text(label).foregroundColor(.secondary)
            Spacer(minLength: 20)
            Text(value).multilineTextAlignment(.trailing)
        }
    }
}
