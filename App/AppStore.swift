import Combine
import Foundation

final class AppStore: ObservableObject {
    @Published private(set) var snapshot: RelaySnapshot
    @Published var lastError: String?
    @Published var lastMessage: String?

    private let engine = ActionEngine()
    private let persistence = SnapshotPersistence()

    init() {
        snapshot = persistence.load() ?? RelaySnapshot()
        consumeSharedInbox()
    }

    var currentCards: [ActionCard] {
        snapshot.cards
            .filter { $0.status == .confirmed || $0.status == .completed }
            .sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
    }

    var proposedCards: [ActionCard] {
        snapshot.cards.filter { $0.status == .proposed }
    }

    var unresolvedRevisionCandidates: [RevisionCandidate] {
        proposedCards.flatMap { engine.revisionCandidates(for: $0, among: snapshot.cards) }
    }

    func source(for id: UUID) -> NoticeSource? {
        snapshot.sources.first(where: { $0.id == id })
    }

    @discardableResult
    func addSource(text: String, imageFileName: String? = nil) -> NoticeSource? {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            lastError = "没有可导入的文字。"
            return nil
        }
        let source = NoticeSource(originalText: clean, imageFileName: imageFileName)
        snapshot.sources.append(source)
        persist()
        return source
    }

    func updateSource(_ source: NoticeSource) {
        replaceSource(source)
        persist()
    }

    func addManualProposal(
        source: NoticeSource,
        childName: String,
        title: String,
        dueDate: Date?,
        assignee: String
    ) {
        let proposal = engine.manualProposal(
            source: source,
            childName: childName,
            assignee: assignee,
            title: title,
            dueDate: dueDate
        )
        snapshot.cards.append(proposal)
        snapshot.selectedChild = childName
        persist()
    }

    func addAIProposals(_ cards: [ActionCard]) {
        snapshot.cards.append(contentsOf: cards.map { card in
            var proposal = card
            proposal.status = .proposed
            proposal.systemWriteState = .notRequested
            return proposal
        })
        persist()
    }

    func updateCard(_ card: ActionCard) {
        replaceCard(card)
        persist()
    }

    func confirm(_ card: ActionCard) {
        var updated = card
        updated.status = .confirmed
        updated.updatedAt = Date()
        replaceCard(updated)
        persist()
        lastMessage = "已确认并加入接力清单。系统日历和提醒尚未写入。"
    }

    func discard(_ card: ActionCard) {
        snapshot.cards.removeAll { $0.id == card.id }
        persist()
    }

    func resolve(_ candidate: RevisionCandidate, resolution: RevisionResolution) {
        guard
            let existing = snapshot.cards.first(where: { $0.id == candidate.existingCardID }),
            let proposed = snapshot.cards.first(where: { $0.id == candidate.proposedCardID })
        else { return }
        let result = engine.resolving(existing: existing, proposed: proposed, as: resolution)
        replaceCard(result.existing)
        replaceCard(result.proposed)
        persist()
        lastMessage = "变更已按您的选择处理，旧来源仍然保留。"
    }

    func setResponsibility(_ state: ResponsibilityState, for card: ActionCard) {
        var updated = card
        updated.responsibilityState = state
        updated.status = state == .completed ? .completed : updated.status
        updated.updatedAt = Date()
        replaceCard(updated)
        persist()
    }

    func assign(_ assignee: String, to card: ActionCard) {
        var updated = card
        updated.assignee = assignee
        updated.responsibilityState = .assigned
        updated.updatedAt = Date()
        replaceCard(updated)
        persist()
    }

    func markSystemWrite(_ state: SystemWriteState, for card: ActionCard) {
        var updated = card
        updated.systemWriteState = state
        updated.updatedAt = Date()
        replaceCard(updated)
        persist()
    }

    func canWriteToSystem(_ card: ActionCard) -> Bool {
        engine.canWriteToSystem(card)
    }

    func updateCaregivers(_ caregivers: [String]) {
        let clean = caregivers.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        snapshot.caregivers = Array(clean.prefix(4))
        if snapshot.caregivers.isEmpty {
            snapshot.caregivers = ["我"]
        }
        persist()
    }

    func deleteAllLocalData() {
        snapshot = RelaySnapshot()
        persistence.delete()
        lastMessage = "设备上的校讯、行动卡和设置已删除。"
    }

    func consumeSharedInbox() {
        guard let defaults = UserDefaults(suiteName: "group.com.appfactory.schoolrelay") else { return }
        let texts = defaults.stringArray(forKey: "pendingNoticeTexts") ?? []
        guard !texts.isEmpty else { return }
        for text in texts {
            _ = addSource(text: text)
        }
        defaults.removeObject(forKey: "pendingNoticeTexts")
        lastMessage = "已接收从其他应用分享的校讯，请在“导入校讯”中核对。"
    }

    private func replaceCard(_ card: ActionCard) {
        guard let index = snapshot.cards.firstIndex(where: { $0.id == card.id }) else { return }
        snapshot.cards[index] = card
    }

    private func replaceSource(_ source: NoticeSource) {
        guard let index = snapshot.sources.firstIndex(where: { $0.id == source.id }) else { return }
        snapshot.sources[index] = source
    }

    private func persist() {
        do {
            try persistence.save(snapshot)
        } catch {
            lastError = "本地保存失败：\(error.localizedDescription)"
        }
    }
}

private struct SnapshotPersistence {
    private var fileURL: URL? {
        let manager = FileManager.default
        guard let base = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let folder = base.appendingPathComponent("SchoolRelay", isDirectory: true)
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("relay-snapshot.json")
    }

    func load() -> RelaySnapshot? {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(RelaySnapshot.self, from: data)
    }

    func save(_ snapshot: RelaySnapshot) throws {
        guard let fileURL else { throw CocoaError(.fileNoSuchFile) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }

    func delete() {
        guard let fileURL else { return }
        try? FileManager.default.removeItem(at: fileURL)
    }
}

