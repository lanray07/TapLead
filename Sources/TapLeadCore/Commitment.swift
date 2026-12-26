import Foundation

public enum CommitmentOwner: String, Codable, CaseIterable, Sendable {
    case me, connection
}

/// A private record made by the user, not an agreement confirmed by the recipient.
public struct Commitment: Codable, Identifiable, Equatable, Sendable {
    public var id = UUID()
    public var leadID: UUID
    public var action: String
    public var owner: CommitmentOwner
    public var due: Date
    public var supportingNote: String
    public var reminder: Bool?
    public private(set) var previousDueDates: [Date]?
    public func revised(action: String, note: String, due: Date, owner: CommitmentOwner, reminder: Bool) -> Self? {
        guard completedAt == nil else { return nil }
        var copy = self
        copy.action = action.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.supportingNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        copy.owner = owner
        copy.reminder = reminder
        if due != self.due {
            copy.previousDueDates = (previousDueDates ?? []) + [self.due]
            copy.due = due
        }
        return copy.isValid ? copy : nil
    }
    public var createdAt: Date
    public private(set) var completedAt: Date?
    public private(set) var completionEvidence: String?

    public init(leadID: UUID, action: String, owner: CommitmentOwner, due: Date,
                supportingNote: String, now: Date = Date()) {
        self.leadID = leadID
        self.action = action.trimmingCharacters(in: .whitespacesAndNewlines)
        self.owner = owner
        self.due = due
        self.supportingNote = supportingNote.trimmingCharacters(in: .whitespacesAndNewlines)
        self.createdAt = now
    }
    public var isValid: Bool {
        !action.isEmpty && action.count <= 240 && !supportingNote.isEmpty && supportingNote.count <= 4000
            && due.timeIntervalSince1970.isFinite
    }
    public func isOverdue(at date: Date) -> Bool { completedAt == nil && due < date }
    @discardableResult public mutating func complete(evidence: String, now: Date = Date()) -> Bool {
        let value = evidence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard completedAt == nil, !value.isEmpty, value.count <= 4000 else { return false }
        reminder = false
        completedAt = now
        completionEvidence = value
        return true
    }
}

public enum CommitmentBrief {
    /// Deterministic preparation: no generated facts, network calls or automatic messages.
    public static func open(for leadID: UUID, in records: [Commitment]) -> [Commitment] {
        records.filter { $0.leadID == leadID && $0.completedAt == nil }.sorted {
            $0.due == $1.due ? $0.id.uuidString < $1.id.uuidString : $0.due < $1.due
        }
    }
}
