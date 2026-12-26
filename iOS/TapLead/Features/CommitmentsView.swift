import SwiftUI
import TapLeadCore

struct CommitmentsView: View {
    @Environment(AppStore.self) private var store
    var leadID: UUID?
    @State private var adding = false
    @State private var completing: Commitment?
    private var records: [Commitment] {
        store.commitments.filter { leadID == nil || $0.leadID == leadID }
            .sorted { $0.due < $1.due }
    }
    var body: some View {
        List {
            if store.demo { DemoBanner() }
            Section {
                Text("Private records on this device. Not synced or confirmed by the other person.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Before your next conversation") {
                if records.allSatisfy({ $0.completedAt != nil }) {
                    Text("No open commitments. Record an action and the note behind it.")
                        .foregroundStyle(.secondary)
                }
                ForEach(records.filter { $0.completedAt == nil }) { record in
                    recordRow(record)
                }
            }
            Section("Completed") {
                ForEach(records.filter { $0.completedAt != nil }) { record in recordRow(record) }
            }
        }
        .navigationTitle("Commitments")
        .toolbar {
            Button { adding = true } label: { Image(systemName: "plus") }
                .accessibilityLabel("Add commitment").disabled(store.leads.isEmpty)
        }
        .sheet(isPresented: $adding) { CommitmentEditor(leadID: leadID) }
        .sheet(item: $completing) { CompletionEditor(record: $0) }
    }
    private func recordRow(_ record: Commitment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: record.action).font(.headline)
            Text(verbatim: store.leads.first { $0.id == record.leadID }?.name ?? "")
                .foregroundStyle(.secondary)
            Text(LocalizedStringKey(record.owner == .me ? "I owe this" : "Waiting on them")).font(.subheadline)
            Label { Text(record.due, format: .dateTime.day().month().year().hour().minute()) }
                icon: { Image(systemName: "calendar") }
            if record.isOverdue(at: Date()) { Text("Overdue").foregroundStyle(.red) }
            Text("Supporting note").font(.caption.bold())
            Text(verbatim: record.supportingNote)
            if let evidence = record.completionEvidence, let date = record.completedAt {
                Text("Completion record").font(.caption.bold())
                Text(verbatim: evidence)
                Text(date, format: .dateTime.day().month().year()).font(.caption)
            } else {
                Button("Record completion") { completing = record }
                    .accessibilityIdentifier("complete-\(record.id)")
            }
        }.padding(.vertical, 8)
    }
}

private struct CommitmentEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var leadID: UUID?
    @State private var selectedID: UUID?
    @State private var action = ""
    @State private var note = ""
    @State private var owner: CommitmentOwner = .me
    @State private var due = Date().addingTimeInterval(86400)
    @State private var voice = false
    private var record: Commitment? {
        guard let id = selectedID else { return nil }
        return Commitment(leadID: id, action: action, owner: owner, due: due, supportingNote: note)
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Connection") {
                    Picker("Connection", selection: $selectedID) {
                        Text("Choose a connection").tag(UUID?.none)
                        ForEach(store.leads) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    }
                }
                Section("The promise") {
                    TextField("What needs to happen?", text: $action, axis: .vertical)
                        .accessibilityIdentifier("commitment-action")
                    Picker("Who owes the action?", selection: $owner) {
                        Text("I owe this").tag(CommitmentOwner.me)
                        Text("Waiting on them").tag(CommitmentOwner.connection)
                    }
                    DatePicker("Due date", selection: $due)
                }
                Section("Supporting note") {
                    TextField("Record the words or context behind this promise", text: $note, axis: .vertical)
                        .lineLimit(4...10).accessibilityIdentifier("commitment-note")
                    Button { voice = true } label: { Label("Add voice note", systemImage: "mic") }
                    Text("Review the action, person and date before saving.").font(.caption)
                }
            }
            .navigationTitle("Add commitment")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if let record { store.addCommitment(record); dismiss() } }
                        .disabled(record?.isValid != true)
                }
            }
            .onAppear { selectedID = leadID }
            .sheet(isPresented: $voice) { VoiceNoteView { note += (note.isEmpty ? "" : "\n") + $0 } }
        }
    }
}

private struct CompletionEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var record: Commitment
    @State private var evidence = ""
    var body: some View {
        NavigationStack {
            Form {
                Text(verbatim: record.action)
                TextField("What was delivered or agreed?", text: $evidence, axis: .vertical)
                    .lineLimit(4...10).accessibilityIdentifier("commitment-evidence")
            }
            .navigationTitle("Record completion")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.completeCommitment(record.id, evidence: evidence); dismiss() }
                        .disabled(evidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || evidence.count > 4000)
                }
            }
        }
    }
}
