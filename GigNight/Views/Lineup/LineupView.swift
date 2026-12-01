import SwiftUI
import SwiftData

struct LineupView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Event.date) private var events: [Event]
    @State private var viewModel = LineupViewModel()
    @Namespace private var scopeNamespace

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    header

                    if viewModel.showsHero(in: events), let next = viewModel.nextEvent(in: events) {
                        NavigationLink(value: next) {
                            NextShowHero(event: next)
                        }
                        .buttonStyle(PressableStyle())
                        .padding(.horizontal, 20)
                        .padding(.bottom, 26)
                    }

                    controls

                    let groups = viewModel.grouped(events)
                    if groups.isEmpty {
                        emptyState
                    } else {
                        ForEach(groups) { group in
                            monthHeader(group.month)
                            ForEach(group.events) { event in
                                NavigationLink(value: event) {
                                    TicketStubCard(event: event)
                                }
                                .buttonStyle(PressableStyle())
                                .contextMenu { menu(for: event) }
                                .padding(.horizontal, 20)
                                .padding(.bottom, 12)
                            }
                        }
                    }
                }
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(Theme.ink.ignoresSafeArea())
            .statusBarFade()
            .toolbar(.hidden, for: .navigationBar)
            .gigDestinations()
            .sheet(item: $viewModel.sheet) { sheet in
                switch sheet {
                case .newEvent: EventEditorView()
                case .smartAdd(let mode): SmartAddView(mode: mode)
                case .settings: SettingsView()
                case .edit(let event): EventEditorView(event: event)
                }
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day()).uppercased())
                    .font(.mono(11, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.textTertiary)
                (Text("GIG").foregroundStyle(Theme.text) + Text("NIGHT").foregroundStyle(Theme.stage))
                    .font(.poster(48))
            }
            Spacer()

            Button {
                viewModel.sheet = .settings
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.surface))
            }
            .buttonStyle(PressableStyle())
            .padding(.bottom, 6)
            .accessibilityLabel("Settings")

            Menu {
                Button("Add Show", systemImage: "square.and.pencil") { viewModel.sheet = .newEvent }
                Section("AI powered") {
                    Button("Scan Ticket or Poster", systemImage: "doc.viewfinder") { viewModel.sheet = .smartAdd(.scan) }
                    Button("Describe a Show", systemImage: "text.bubble") { viewModel.sheet = .smartAdd(.describe) }
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.stage))
            }
            .padding(.bottom, 6)
            .accessibilityLabel("Add show")
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 20)
    }

    private var controls: some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                ForEach(LineupViewModel.Scope.allCases, id: \.self) { item in
                    Button {
                        withAnimation(.snappy(duration: 0.3)) { viewModel.scope = item }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(viewModel.scope == item ? Theme.ink : Theme.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background {
                                if viewModel.scope == item {
                                    Capsule()
                                        .fill(Theme.text)
                                        .matchedGeometryEffect(id: "scope", in: scopeNamespace)
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(Capsule().fill(Theme.surface))

            Spacer()

            Menu {
                Picker("Status", selection: $viewModel.statusFilter.animation(.snappy)) {
                    Text("All statuses").tag(EventStatus?.none)
                    ForEach(EventStatus.allCases) { status in
                        Label(status.title, systemImage: status.symbol).tag(EventStatus?.some(status))
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    if let filter = viewModel.statusFilter {
                        Circle().fill(filter.color).frame(width: 7, height: 7)
                        Text(filter.short)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(viewModel.statusFilter == nil ? Theme.textSecondary : Theme.text)
                .padding(.horizontal, 14)
                .frame(height: 42)
                .background(Capsule().fill(Theme.surface))
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 4)
    }

    private func monthHeader(_ month: Date) -> some View {
        HStack(spacing: 12) {
            Text(month.formatted(.dateTime.month(.wide).year()).uppercased())
                .font(.mono(11, weight: .bold))
                .tracking(1.8)
                .foregroundStyle(Theme.textTertiary)
            Rectangle()
                .fill(Theme.line)
                .frame(height: 1)
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private func menu(for event: Event) -> some View {
        Picker("Status", selection: Binding(
            get: { event.status },
            set: { viewModel.setStatus($0, for: event) }
        )) {
            ForEach(EventStatus.allCases) { status in
                Label(status.title, systemImage: status.symbol).tag(status)
            }
        }
        Button("Edit", systemImage: "pencil") { viewModel.sheet = .edit(event) }
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) {
            withAnimation { viewModel.delete(event, in: context) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "ticket")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.stage)
                .frame(width: 76, height: 76)
                .background(Circle().fill(Theme.stage.opacity(0.12)))
            Text(viewModel.scope == .past ? "No shows in the books yet" : "Nothing on the calendar")
                .font(.poster(28))
                .foregroundStyle(Theme.text)
            Text("Save a show you're eyeing — or scan a ticket and let AI fill it in.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button {
                    viewModel.sheet = .newEvent
                } label: {
                    Text("Add a show")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Theme.stage))
                }
                Button {
                    viewModel.sheet = .smartAdd(.scan)
                } label: {
                    Label("Scan", systemImage: "sparkles")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Capsule().fill(Theme.surface))
                }
            }
            .buttonStyle(PressableStyle())
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 40)
        .padding(.top, 60)
    }
}

#Preview {
    LineupView()
        .modelContainer(for: [Event.self, Artist.self, Venue.self, EventPhoto.self], inMemory: true)
        .preferredColorScheme(.dark)
}
