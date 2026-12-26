import Foundation
import XCTest
@testable import TapLeadCore

final class CommitmentTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    func testLegacySnapshotAndRoundTrip() throws {
        let legacy = Data(#"{"cards":[],"leads":[],"pendingLeadIDs":[],"deletedLeadIDs":[],"demo":false}"#.utf8)
        var snapshot = try JSONDecoder().decode(AppSnapshot.self, from: legacy)
        XCTAssertNil(snapshot.commitments)
        snapshot.commitments = [Commitment(leadID: UUID(), action: "Send proposal", owner: .me,
                                           due: now, supportingNote: "Send it Friday", now: now)]
        let decoded = try JSONDecoder().decode(AppSnapshot.self, from: JSONEncoder().encode(snapshot))
        XCTAssertEqual(decoded.commitments, snapshot.commitments)
    }
    func testEvidenceRequiredAndCompletionCannotBeOverwritten() {
        var record = Commitment(leadID: UUID(), action: " Send proposal ", owner: .me,
                                due: now.addingTimeInterval(-1), supportingNote: "Send it Friday", now: now)
        XCTAssertTrue(record.isValid)
        XCTAssertEqual(record.action, "Send proposal")
        XCTAssertTrue(record.isOverdue(at: now))
        XCTAssertFalse(record.complete(evidence: "  ", now: now))
        XCTAssertNil(record.completedAt)
        XCTAssertTrue(record.complete(evidence: "Delivered by email", now: now))
        XCTAssertFalse(record.isOverdue(at: now))
        XCTAssertFalse(record.complete(evidence: "Replacement", now: now))
        XCTAssertEqual(record.completionEvidence, "Delivered by email")
    }
    func testBriefSeparatesConnectionsAndCompletedRecords() {
        let person = UUID()
        let first = Commitment(leadID: person, action: "Proposal", owner: .me, due: now, supportingNote: "Agreed")
        var completed = Commitment(leadID: person, action: "Call", owner: .connection, due: now, supportingNote: "Agreed")
        completed.complete(evidence: "Call held")
        let other = Commitment(leadID: UUID(), action: "Invoice", owner: .me, due: now, supportingNote: "Agreed")
        XCTAssertEqual(CommitmentBrief.open(for: person, in: [completed, other, first]), [first])
    }
    func testBoundsAndMissingContext() {
        XCTAssertFalse(Commitment(leadID: UUID(), action: "Action", owner: .me, due: now, supportingNote: " ").isValid)
        XCTAssertFalse(Commitment(leadID: UUID(), action: String(repeating: "x", count: 241), owner: .me, due: now, supportingNote: "Note").isValid)
    }
}
