import Foundation

public enum CardStatus: String, Codable, CaseIterable {
    case proposed
    case confirmed
    case completed
    case superseded
    case cancelled
}

public enum ResponsibilityState: String, Codable, CaseIterable {
    case assigned
    case viewed
    case completed

    public var displayName: String {
        switch self {
        case .assigned: return "已指派"
        case .viewed: return "已查看"
        case .completed: return "已完成"
        }
    }
}

public enum SystemWriteState: String, Codable {
    case notRequested
    case reminderWritten
    case calendarWritten
    case failed
}

public enum RevisionResolution: String, Codable, CaseIterable {
    case keepBoth
    case merge
    case replace
}

public struct NoticeSource: Codable, Identifiable, Hashable {
    public var id: UUID
    public var capturedAt: Date
    public var originalText: String
    public var editableText: String
    public var imageFileName: String?

    public init(
        id: UUID = UUID(),
        capturedAt: Date = Date(),
        originalText: String,
        editableText: String? = nil,
        imageFileName: String? = nil
    ) {
        self.id = id
        self.capturedAt = capturedAt
        self.originalText = originalText
        self.editableText = editableText ?? originalText
        self.imageFileName = imageFileName
    }
}

public struct ActionCard: Codable, Identifiable, Hashable {
    public var id: UUID
    public var childName: String
    public var title: String
    public var dueDate: Date?
    public var items: [String]
    public var assignee: String
    public var sourceIDs: [UUID]
    public var confidence: Double?
    public var status: CardStatus
    public var responsibilityState: ResponsibilityState
    public var revisionOf: UUID?
    public var systemWriteState: SystemWriteState
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: UUID = UUID(),
        childName: String,
        title: String,
        dueDate: Date? = nil,
        items: [String] = [],
        assignee: String,
        sourceIDs: [UUID],
        confidence: Double? = nil,
        status: CardStatus = .proposed,
        responsibilityState: ResponsibilityState = .assigned,
        revisionOf: UUID? = nil,
        systemWriteState: SystemWriteState = .notRequested,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.childName = childName
        self.title = title
        self.dueDate = dueDate
        self.items = items
        self.assignee = assignee
        self.sourceIDs = sourceIDs
        self.confidence = confidence
        self.status = status
        self.responsibilityState = responsibilityState
        self.revisionOf = revisionOf
        self.systemWriteState = systemWriteState
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct RevisionCandidate: Identifiable, Equatable {
    public let id: UUID
    public let existingCardID: UUID
    public let proposedCardID: UUID
    public let reasons: [String]

    public init(existingCardID: UUID, proposedCardID: UUID, reasons: [String]) {
        self.id = UUID()
        self.existingCardID = existingCardID
        self.proposedCardID = proposedCardID
        self.reasons = reasons
    }
}

public struct RelaySnapshot: Codable {
    public var sources: [NoticeSource]
    public var cards: [ActionCard]
    public var caregivers: [String]
    public var selectedChild: String

    public init(
        sources: [NoticeSource] = [],
        cards: [ActionCard] = [],
        caregivers: [String] = ["我", "另一位照护者"],
        selectedChild: String = ""
    ) {
        self.sources = sources
        self.cards = cards
        self.caregivers = caregivers
        self.selectedChild = selectedChild
    }
}

