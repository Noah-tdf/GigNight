import SwiftUI
import SwiftData

struct LineupView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Event.date) private var events: [Event]

    @State private var scope: Scope = .upcoming
    @State private var statusFilter: EventStatus?
    @State private var showingEditor = false
    @State private var editingEvent: Event?
    @Namespace private var scopeNamespace

    enum Scope: String, CaseIterable {
        case upcoming = "Upcoming"
        case past = "Past"
        case all = "All"
    }

    private var nextEvent: Event? {
        events.first { $0.isUpcoming && $0.status != .attended }
    }

    private var filtered: [Event] {
        var list: [Event]
        switch scope {
        case .upcoming: list = events.filter(\.isUpcoming)
        case .past: list = Array(events.filter { !$0.isUpcoming }.reversed())
        case .all: list = events
        }
        if let statusFilter {
            list = list.filter { $0.status == statusFilter }
        }
        return list
    }

    private var grouped: [(month: Date, events: [Event])] {
        let cal = Calendar.current
        var result: [(month: Date, events: [Event])] = []
        for event in filtered {
            let month = cal.date(from: cal.dateComponents([.year, .month], from: event.date)) ?? event.date
            if let last = result.last, last.month == month {
                result[result.count - 1].events.append(event)
            } else {
                result.append((month, [event]))
            }
        }
        return result
    }

    private var showsHero: Bool {
        scope == .upcoming && statusFilter == nil && nextEvent != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    header

                    if showsHero, let next = nextEvent {
                        NavigationLink(value: next) {
                            NextShowHero(event: next)
                        }
                        .buttonStyle(PressableStyle())
                        .padding(.horizontal, 20)
                        .padding(.bottom, 26)
                    }

                    controls

                    if filtered.isEmpty {
                        emptyState
                    } else {
                        ForEach(grouped, id: \.month) { group in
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
            .sheet(isPresented: $showingEditor) {
                EventEditorView()
            }
            .sheet(item: $editingEvent) { event in
                EventEditorView(event: event)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .bottom) {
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
                showingEditor = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.stage))
            }
            .buttonStyle(PressableStyle())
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
                ForEach(Scope.allCases, id: \.self) { item in
                    Button {
                        withAnimation(.snappy(duration: 0.3)) { scope = item }
                    } label: {
                        Text(item.rawValue)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(scope == item ? Theme.ink : Theme.textSecondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background {
                                if scope == item {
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
                Picker("Status", selection: $statusFilter.animation(.snappy)) {
                    Text("All statuses").tag(EventStatus?.none)
                    ForEach(EventStatus.allCases) { status in
                        Label(status.title, systemImage: status.symbol).tag(EventStatus?.some(status))
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    if let statusFilter {
                        Circle().fill(statusFilter.color).frame(width: 7, height: 7)
                        Text(statusFilter.short)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(statusFilter == nil ? Theme.textSecondary : Theme.text)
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
            set: { newValue in
                event.status = newValue
                Task { await ReminderService.sync(event) }
            }
        )) {
            ForEach(EventStatus.allCases) { status in
                Label(status.title, systemImage: status.symbol).tag(status)
            }
        }
        Button("Edit", systemImage: "pencil") { editingEvent = event }
        Divider()
        Button("Delete", systemImage: "trash", role: .destructive) {
            withAnimation { EventActions.delete(event, in: context) }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "ticket")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Theme.stage)
                .frame(width: 76, height: 76)
                .background(Circle().fill(Theme.stage.opacity(0.12)))
            Text(scope == .past ? "No shows in the books yet" : "Nothing on the calendar")
                .font(.poster(28))
                .foregroundStyle(Theme.text)
            Text("Save a show you're eyeing — you can track it from interested all the way to the encore.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button {
                showingEditor = true
            } label: {
                Text("Add a show")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Theme.stage))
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
