import XCTest
@testable import SchoolRelayCore

final class ActionEngineTests: XCTestCase {
    private let engine = ActionEngine()

    func testManualProposalKeepsSourceAndEditedDeadline() {
        let source = NoticeSource(originalText: "周五交表", editableText: "周五交表\n请携带登记表")
        let deadline = Date(timeIntervalSince1970: 1_800_000_000)
        let card = engine.manualProposal(
            source: source,
            childName: "小禾",
            assignee: "我",
            title: "提交登记表",
            dueDate: deadline
        )

        XCTAssertEqual(card.sourceIDs, [source.id])
        XCTAssertEqual(card.dueDate, deadline)
        XCTAssertEqual(card.status, .proposed)
    }

    func testTwoScreenshotSourcesCreateIndependentEditableProposals() {
        let first = NoticeSource(originalText: "周五交表")
        let second = NoticeSource(originalText: "周五带彩笔")
        let editedDeadline = Date(timeIntervalSince1970: 1_800_086_400)

        let firstCard = engine.manualProposal(
            source: first,
            childName: "孩子",
            assignee: "我",
            title: "提交登记表",
            dueDate: editedDeadline
        )
        let secondCard = engine.manualProposal(
            source: second,
            childName: "孩子",
            assignee: "我",
            title: "准备彩笔"
        )

        XCTAssertEqual(firstCard.sourceIDs, [first.id])
        XCTAssertEqual(secondCard.sourceIDs, [second.id])
        XCTAssertEqual(firstCard.dueDate, editedDeadline)
        XCTAssertNotEqual(firstCard.sourceIDs, secondCard.sourceIDs)
    }

    func testDateChangeCreatesRevisionCandidateWithoutOverwritingOldCard() {
        let old = ActionCard(
            childName: "小禾",
            title: "春游集合",
            dueDate: Date(timeIntervalSince1970: 1_800_000_000),
            assignee: "我",
            sourceIDs: [UUID()],
            status: .confirmed
        )
        let new = ActionCard(
            childName: "小禾",
            title: "春游集合",
            dueDate: Date(timeIntervalSince1970: 1_800_345_600),
            assignee: "另一位照护者",
            sourceIDs: [UUID()]
        )

        let candidates = engine.revisionCandidates(for: new, among: [old])

        XCTAssertEqual(candidates.count, 1)
        XCTAssertEqual(candidates.first?.reasons, ["截止日期不同"])
        XCTAssertEqual(old.status, .confirmed)
    }

    func testReplaceMarksOnlyNewCardCurrent() {
        let old = ActionCard(
            childName: "小禾",
            title: "活动",
            assignee: "我",
            sourceIDs: [UUID()],
            status: .confirmed
        )
        let proposed = ActionCard(
            childName: "小禾",
            title: "活动",
            assignee: "我",
            sourceIDs: [UUID()]
        )

        let result = engine.resolving(existing: old, proposed: proposed, as: .replace)

        XCTAssertEqual(result.existing.status, .superseded)
        XCTAssertEqual(result.proposed.status, .confirmed)
        XCTAssertEqual(result.proposed.revisionOf, old.id)
    }

    func testUnconfirmedCardCannotWriteToSystem() {
        let proposal = ActionCard(
            childName: "小禾",
            title: "带水杯",
            assignee: "我",
            sourceIDs: [UUID()]
        )

        XCTAssertFalse(engine.canWriteToSystem(proposal))
        var confirmed = proposal
        confirmed.status = .confirmed
        XCTAssertTrue(engine.canWriteToSystem(confirmed))
    }

    func testNoDeadlineManualFallbackRemainsUsable() {
        let source = NoticeSource(originalText: "请准备一个纸袋，时间另行通知")
        let card = engine.manualProposal(
            source: source,
            childName: "小禾",
            assignee: "我",
            title: nil,
            dueDate: nil
        )

        XCTAssertNil(card.dueDate)
        XCTAssertEqual(card.title, "请准备一个纸袋，时间另行通知")
        XCTAssertEqual(card.confidence, nil)
    }

    func testDifferentChildrenDoNotCreateFalseRevision() {
        let old = ActionCard(
            childName: "小禾",
            title: "交健康表",
            dueDate: Date(timeIntervalSince1970: 1_800_000_000),
            assignee: "我",
            sourceIDs: [UUID()],
            status: .confirmed
        )
        let proposed = ActionCard(
            childName: "小川",
            title: "交健康表",
            dueDate: Date(timeIntervalSince1970: 1_800_345_600),
            assignee: "我",
            sourceIDs: [UUID()]
        )

        XCTAssertTrue(engine.revisionCandidates(for: proposed, among: [old]).isEmpty)
    }

    func testSnapshotRoundTripPreservesHandoffAndRevisionState() throws {
        let source = NoticeSource(originalText: "带彩笔")
        let card = ActionCard(
            childName: "小禾",
            title: "准备彩笔",
            assignee: "另一位照护者",
            sourceIDs: [source.id],
            status: .confirmed,
            responsibilityState: .viewed,
            revisionOf: UUID(),
            systemWriteState: .reminderWritten
        )
        let snapshot = RelaySnapshot(sources: [source], cards: [card], selectedChild: "小禾")

        let encoded = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(RelaySnapshot.self, from: encoded)

        XCTAssertEqual(decoded.cards.first?.assignee, "另一位照护者")
        XCTAssertEqual(decoded.cards.first?.responsibilityState, .viewed)
        XCTAssertEqual(decoded.cards.first?.sourceIDs, [source.id])
        XCTAssertNotNil(decoded.cards.first?.revisionOf)
        XCTAssertEqual(decoded.cards.first?.systemWriteState, .reminderWritten)
    }

    func testFreshSnapshotDoesNotInventAnotherCaregiver() {
        XCTAssertEqual(RelaySnapshot().caregivers, ["我"])
    }
}
