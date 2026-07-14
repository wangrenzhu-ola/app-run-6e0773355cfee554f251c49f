import Foundation

public struct ActionEngine {
    public init() {}

    public func manualProposal(
        source: NoticeSource,
        childName: String,
        assignee: String,
        title: String? = nil,
        dueDate: Date? = nil
    ) -> ActionCard {
        let cleanTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let fallbackTitle = firstMeaningfulLine(in: source.editableText)
        return ActionCard(
            childName: childName,
            title: cleanTitle?.isEmpty == false ? cleanTitle! : fallbackTitle,
            dueDate: dueDate,
            assignee: assignee,
            sourceIDs: [source.id],
            confidence: nil
        )
    }

    public func revisionCandidates(
        for proposed: ActionCard,
        among existing: [ActionCard],
        calendar: Calendar = .current
    ) -> [RevisionCandidate] {
        existing.compactMap { current in
            guard current.status == .confirmed || current.status == .completed else { return nil }
            guard normalized(current.childName) == normalized(proposed.childName) else { return nil }
            guard titlesOverlap(current.title, proposed.title) else { return nil }

            var reasons: [String] = []
            if let oldDate = current.dueDate, let newDate = proposed.dueDate,
               !calendar.isDate(oldDate, inSameDayAs: newDate) {
                reasons.append("截止日期不同")
            }
            if Set(current.items.map(normalized)) != Set(proposed.items.map(normalized)) {
                reasons.append("携带或准备要求不同")
            }
            guard !reasons.isEmpty else { return nil }
            return RevisionCandidate(existingCardID: current.id, proposedCardID: proposed.id, reasons: reasons)
        }
    }

    public func resolving(
        existing: ActionCard,
        proposed: ActionCard,
        as resolution: RevisionResolution
    ) -> (existing: ActionCard, proposed: ActionCard) {
        var old = existing
        var new = proposed
        let now = Date()

        switch resolution {
        case .keepBoth:
            new.revisionOf = old.id
            new.status = .confirmed
        case .merge:
            old.title = new.title
            old.dueDate = new.dueDate ?? old.dueDate
            old.items = Array(Set(old.items + new.items)).sorted()
            old.sourceIDs = Array(Set(old.sourceIDs + new.sourceIDs))
            old.updatedAt = now
            new.status = .superseded
            new.revisionOf = old.id
        case .replace:
            old.status = .superseded
            old.updatedAt = now
            new.status = .confirmed
            new.revisionOf = old.id
        }
        new.updatedAt = now
        return (old, new)
    }

    public func canWriteToSystem(_ card: ActionCard) -> Bool {
        card.status == .confirmed && card.systemWriteState == .notRequested
    }

    private func firstMeaningfulLine(in text: String) -> String {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty }) ?? "未命名事项"
    }

    private func titlesOverlap(_ lhs: String, _ rhs: String) -> Bool {
        let left = normalized(lhs)
        let right = normalized(rhs)
        guard !left.isEmpty, !right.isEmpty else { return false }
        return left.contains(right) || right.contains(left) || tokenSimilarity(left, right) >= 0.45
    }

    private func tokenSimilarity(_ lhs: String, _ rhs: String) -> Double {
        let left = Set(lhs.map(String.init))
        let right = Set(rhs.map(String.init))
        let union = left.union(right)
        guard !union.isEmpty else { return 0 }
        return Double(left.intersection(right).count) / Double(union.count)
    }

    private func normalized(_ value: String) -> String {
        value.lowercased().filter { !$0.isWhitespace && !$0.isPunctuation }
    }
}

