import SwiftUI
import TapLeadCore

struct CommitmentsView: View {
    @Environment(AppStore.self) private var store
    var leadID: UUID?
    @State private var adding = false
    @State private var editing: Commitment?
    @State private var deleting: Commitment?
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
            if records.contains(where: { $0.completedAt != nil }) {
                Section("Completed") {
                ForEach(records.filter { $0.completedAt != nil }) { record in recordRow(record) }
                }
            }
        }
        .navigationTitle("Commitments")
        .toolbar {
            Button { adding = true } label: { Image(systemName: "plus") }
                .accessibilityLabel("Add commitment").disabled(store.leads.isEmpty)
        }
        .sheet(isPresented: $adding) { CommitmentEditor(leadID: leadID) }
        .sheet(item: $editing) { CommitmentEditor(leadID: $0.leadID, original: $0) }
        .alert("Delete commitment?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), presenting: deleting) { item in
            Button("Delete", role: .destructive) { store.deleteCommitment(item.id) }
            Button("Cancel", role: .cancel) {}
        } message: { item in Text(verbatim: item.action) }
        .sheet(item: $completing) { CompletionEditor(record: $0) }
    }
    private func recordRow(_ record: Commitment) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                Text(verbatim: record.action).font(.headline)
                Spacer()
                Menu {
                    if record.completedAt == nil {
                        Button("Edit commitment") { editing = record }
                    }
                    Button("Delete", role: .destructive) { deleting = record }
                } label: {
                    Image(systemName: "ellipsis.circle").frame(width: 44, height: 44)
                }.accessibilityLabel("Commitment options")
            }
            if let history = record.previousDueDates, !history.isEmpty {
                DisclosureGroup("Previous deadlines") {
                    ForEach(history.indices, id: \.self) { index in
                        Text(history[index], format: .dateTime.day().month().year().hour().minute())
                    }
                }
            }
            if record.reminder == true { Label("Reminder", systemImage: "bell") }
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
                    .buttonStyle(.borderedProminent)
            }
        }.padding(.vertical, 8)
    }
}

struct CommitmentEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var leadID: UUID?
    var original: Commitment?
    var initialOwner: CommitmentOwner = .me
    @State private var busy = false
    @State private var failure: String?
    @State private var reminder = false
    @State private var initialized = false
    @State private var selectedID: UUID?
    @State private var action = ""
    @State private var note = ""
    @State private var owner: CommitmentOwner = .me
    @State private var due = Date().addingTimeInterval(86400)
    @State private var voice = false
    private var record: Commitment? {
        guard let id = selectedID else { return nil }
        let base = original ?? Commitment(leadID: id, action: action, owner: owner, due: due, supportingNote: note)
        return base.revised(action: action, note: note, due: due, owner: owner, reminder: reminder)
    }
    @MainActor private func save(_ value: Commitment) async {
        defer { busy = false }
        do {
            if reminder { try await NotificationService.schedule(id: value.id, date: due, commitment: true) }
            guard store.saveCommitment(value, replacing: original) else {
                if reminder {
                    NotificationService.cancel(value.id)
                    if let original, original.reminder == true, original.due > Date() {
                        try await NotificationService.schedule(id: original.id, date: original.due, commitment: true)
                    }
                }
                failure = String(localized: "Your changes could not be saved. Please try again.")
                return
            }
            if !reminder { NotificationService.cancel(value.id) }
            dismiss()
        } catch { failure = error.localizedDescription }
    }
    var body: some View {
        NavigationStack {
            Form {
                if let failure { Text(verbatim: failure).foregroundStyle(.red) }
                Text("Private records on this device. Not synced or confirmed by the other person.")
                    .font(.caption).foregroundStyle(.secondary)
                Section("Connection") {
                    Picker("Connection", selection: $selectedID) {
                        Text("Choose a connection").tag(UUID?.none)
                        ForEach(store.leads) { Text(verbatim: $0.name).tag(Optional($0.id)) }
                    }.accessibilityIdentifier("commitment-connection").disabled(leadID != nil)
                }
                Section("The promise") {
                    TextField("What needs to happen?", text: $action, axis: .vertical)
                        .accessibilityIdentifier("commitment-action")
                    Picker("Who owes the action?", selection: $owner) {
                        Text("I owe this").tag(CommitmentOwner.me)
                        Text("Waiting on them").tag(CommitmentOwner.connection)
                    }
                    DatePicker("Due date", selection: $due)
                    Toggle("Add reminder", isOn: $reminder)
                    if reminder && due <= Date() { Text("Choose a future follow-up date.").foregroundStyle(.red) }
                }
                Section("Supporting note") {
                    TextField("Record the words or context behind this promise", text: $note, axis: .vertical)
                        .lineLimit(4...10).accessibilityIdentifier("commitment-note")
                    Button { voice = true } label: { Label("Add voice note", systemImage: "mic") }
                    Text("Review the action, person and date before saving.").font(.caption)
                }
            }
            .navigationTitle(LocalizedStringKey(original == nil ? "Add commitment" : "Edit commitment"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if let record, !busy { busy = true; Task { await save(record) } } }
                        .disabled(record?.isValid != true || busy || (reminder && due <= Date()))
                }
            }
            .disabled(busy)
            .interactiveDismissDisabled(busy)
            .onAppear {
                guard !initialized else { return }
                initialized = true
                owner = initialOwner
                selectedID = leadID
                if let original {
                    action = original.action
                    note = original.supportingNote
                    owner = original.owner
                    due = original.due
                    reminder = original.reminder == true
                }
            }
            .sheet(isPresented: $voice) { VoiceNoteView { note += (note.isEmpty ? "" : "\n") + $0 } }
        }
    }
}

private struct CompletionEditor: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    var record: Commitment
    @State private var evidence = ""
    @State private var failed = false
    var body: some View {
        NavigationStack {
            Form {
                if failed { Text("Your changes could not be saved. Please try again.").foregroundStyle(.red) }
                Text(verbatim: record.action)
                TextField("What was delivered or agreed?", text: $evidence, axis: .vertical)
                    .lineLimit(4...10).accessibilityIdentifier("commitment-evidence")
            }
            .navigationTitle("Record completion")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if store.completeCommitment(record.id, evidence: evidence) { dismiss() } else { failed = true } }
                        .disabled(evidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || evidence.count > 4000)
                }
            }
        }
    }
}
