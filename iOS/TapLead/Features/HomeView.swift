import SwiftUI
import TapLeadCore

struct HomeView: View {
    @Environment(AppStore.self) private var store
    @State private var newLead = false
    @State private var adding = false
    @State private var owner: CommitmentOwner = .me
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if store.demo { DemoBanner() }
                Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
                NavigationLink { CommitmentsView() } label: {
                    HStack {
                        Text("Commitments").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        Spacer()
                        Image(systemName: "arrow.forward.circle.fill").font(.title)
                    }
                }.accessibilityIdentifier("open-commitments")
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    agenda(at: context.date)
                }
                if !store.leads.isEmpty {
                    PrimaryButton(title: "Add commitment", icon: "plus") { adding = true }
                }
                HStack {
                    Button { newLead = true } label: { Label("Add connection", systemImage: "person.badge.plus") }
                    Spacer()
                    Button { store.showEvent = true } label: { Label("Share my card", systemImage: "qrcode") }
                    Button { store.showVoiceCommand = true } label: {
                        Image(systemName: "mic.fill").frame(width: 44, height: 44)
                    }.accessibilityLabel("Tell TapLead your next move")
                }.font(.subheadline.bold()).frame(minHeight: 48)
                Divider()
                HStack {
                    Text("Follow-ups due").font(.title2.bold())
                    Spacer()
                    Button("See all") { store.tab = 2 }
                }
                if store.dueLeads.isEmpty { Text("All caught up").foregroundStyle(.secondary) }
                ForEach(store.dueLeads.prefix(3)) { lead in
                    NavigationLink { LeadDetailView(leadID: lead.id) } label: { LeadRow(lead: lead) }.buttonStyle(.plain)
                }
                if !store.syncMessage.isEmpty { Text(verbatim: store.syncMessage).font(.caption).foregroundStyle(.secondary) }
            }.frame(maxWidth: 780).padding(22).frame(maxWidth: .infinity)
        }
        .background(Palette.canvas).navigationTitle("TapLead").navigationBarTitleDisplayMode(.inline)
        .refreshable { await store.synchronize() }
        .sheet(isPresented: $newLead) { LeadEditor() }
        .sheet(isPresented: $adding) { CommitmentEditor(initialOwner: owner) }
    }

    private func agenda(at now: Date) -> some View {
        let open = store.commitments.filter { $0.completedAt == nil }
        let queue = open.filter { $0.owner == owner }.sorted { $0.due < $1.due }
        return VStack(alignment: .leading, spacing: 18) {
            let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
            layout {
                lane(.me, title: "I owe this", count: open.filter { $0.owner == .me }.count)
                lane(.connection, title: "Waiting on them", count: open.filter { $0.owner == .connection }.count)
            }
            if store.leads.isEmpty {
                Text("Add a connection to record your first commitment.").foregroundStyle(.secondary)
            } else if queue.isEmpty {
                Text("No open commitments. Record an action and the note behind it.").foregroundStyle(.secondary)
            }
            ForEach(queue.prefix(3)) { record in
                NavigationLink { CommitmentsView(leadID: record.leadID) } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: record.isOverdue(at: now) ? "clock.badge.exclamationmark" : "circle")
                            .foregroundStyle(record.isOverdue(at: now) ? Color.red : Color.secondary)
                        VStack(alignment: .leading, spacing: 5) {
                            Text(verbatim: record.action).font(.headline)
                            Text(verbatim: store.leads.first { $0.id == record.leadID }?.name ?? "").foregroundStyle(.secondary)
                            if record.isOverdue(at: now) { Text("Overdue").foregroundStyle(.red).font(.caption.bold()) }
                            Text(record.due, format: .dateTime.day().month().hour().minute()).font(.subheadline)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward").foregroundStyle(.secondary)
                    }.contentShape(Rectangle())
                }.buttonStyle(.plain)
            }
            NavigationLink { CommitmentsView() } label: {
                Label("Before your next conversation", systemImage: "text.book.closed")
                    .font(.subheadline.bold()).frame(minHeight: 44)
            }
        }.padding(18).background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }

    private func lane(_ value: CommitmentOwner, title: LocalizedStringKey, count: Int) -> some View {
        Button { owner = value } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(count, format: .number).font(.system(.title, design: .rounded, weight: .bold))
                Text(title).font(.subheadline.bold()).fixedSize(horizontal: false, vertical: true)
            }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(owner == value ? Color.white : Color.primary)
                .background(owner == value ? Palette.accent : Palette.canvas, in: RoundedRectangle(cornerRadius: 16))
        }.buttonStyle(.plain).accessibilityAddTraits(owner == value ? .isSelected : [])
    }
}
