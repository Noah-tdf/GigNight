import SwiftUI
import SwiftData

/// Browse real upcoming concerts (Ticketmaster Discovery API) and add them in one tap.
struct DiscoverView: View {
    @Environment(\.modelContext) private var context
    @Query private var savedEvents: [Event]
    @State private var viewModel = DiscoverViewModel()
    @FocusState private var searchFocused: Bool

    private var savedIDs: Set<String> {
        Set(savedEvents.compactMap(\.ticketmasterID))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    header
                    searchBar
                    content
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.ink.ignoresSafeArea())
            .statusBarFade()
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { await viewModel.search() }
            .task { if case .idle = viewModel.phase { await viewModel.search() } }
            .overlay(alignment: .bottom) { toast }
            .sheet(item: $viewModel.selected) { event in
                DiscoverDetailSheet(
                    event: event,
                    isSaved: savedIDs.contains(event.id),
                    onAdd: { viewModel.add(event, in: context) }
                )
            }
            .sheet(isPresented: $viewModel.showingSettings, onDismiss: {
                Task { await viewModel.search() }
            }) {
                SettingsView()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("LIVE NEAR \(viewModel.city.uppercased())")
                .font(.mono(11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(Theme.textTertiary)
            Text("DISCOVER")
                .font(.poster(48))
                .foregroundStyle(Theme.text)
        }
        .padding(.top, 10)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Theme.textTertiary)
                TextField("Artist or keyword", text: $viewModel.keyword)
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .onSubmit { Task { await viewModel.search() } }
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Capsule().fill(Theme.surface))

            HStack(spacing: 6) {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(Theme.stage)
                TextField("City", text: $viewModel.city)
                    .submitLabel(.search)
                    .onSubmit { Task { await viewModel.search() } }
                    .frame(width: 92)
            }
            .padding(.horizontal, 14)
            .frame(height: 46)
            .background(Capsule().fill(Theme.surface))
        }
        .font(.system(size: 15, weight: .medium))
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .idle, .loading:
            ForEach(0..<3, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Theme.surface)
                    .frame(height: 300)
                    .overlay(ProgressView())
            }
        case .missingKey:
            missingKeyState
        case .empty:
            message(icon: "music.note.list", title: "No concerts found",
                    text: "Try another city or clear the keyword.")
        case .failed(let error):
            message(icon: "exclamationmark.triangle", title: "Couldn't load concerts", text: error)
        case .loaded:
            ForEach(viewModel.events) { event in
                Button {
                    viewModel.selected = event
                } label: {
                    DiscoverEventCard(event: event, isSaved: savedIDs.contains(event.id)) {
                        withAnimation(.snappy) { _ = viewModel.add(event, in: context) }
                    }
                }
                .buttonStyle(PressableStyle())
                .task { await viewModel.loadMoreIfNeeded(after: event) }
            }
            if viewModel.isLoadingMore {
                ProgressView().frame(maxWidth: .infinity).padding()
            }
            if viewModel.isFeatured {
                Button {
                    viewModel.showingSettings = true
                } label: {
                    Text("Connect Ticketmaster in Settings for more shows")
                        .font(.mono(10, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .buttonStyle(.plain)
            } else {
                Text("Concert data from Ticketmaster")
                    .font(.mono(10, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
        }
    }

    private var missingKeyState: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "ticket.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 56, height: 56)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.stage))
            Text("Connect Ticketmaster")
                .font(.poster(30))
                .foregroundStyle(Theme.text)
            Text("Discover pulls real upcoming concerts in your city — with photos, prices and venues — and adds them to your lineup in one tap. Add a free Ticketmaster API key to turn it on.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.textSecondary)
            Button {
                viewModel.showingSettings = true
            } label: {
                Text("Add API key")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(Theme.stage))
            }
            .buttonStyle(PressableStyle())
        }
        .cardStyle(padding: 22)
        .padding(.top, 8)
    }

    private func message(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
            Text(title)
                .font(.poster(26))
                .foregroundStyle(Theme.text)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    @ViewBuilder
    private var toast: some View {
        if let name = viewModel.lastAddedName {
            Label("\(name) added to your lineup", systemImage: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Capsule().fill(Theme.sage))
                .padding(.bottom, 16)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.snappy, value: viewModel.lastAddedName)
        }
    }
}

/// Big photo card for a Ticketmaster concert.
struct DiscoverEventCard: View {
    let event: DiscoveredEvent
    let isSaved: Bool
    let onAdd: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .topLeading) {
                AsyncImage(url: event.imageURL) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        PosterArt(color: Theme.stage, seed: event.id.hashValue, grain: false)
                    }
                }
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .clipped()

                VStack(spacing: 0) {
                    Text(event.date.gnMonth)
                        .font(.mono(10, weight: .bold))
                    Text(event.date.gnDay)
                        .font(.poster(28))
                }
                .foregroundStyle(Theme.paperInk)
                .frame(width: 54, height: 58)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Theme.paper))
                .padding(14)
            }

            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text((event.artistName ?? event.name).uppercased())
                        .font(.poster(24))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("\(event.venueName) · \(event.date.formatted(.dateTime.weekday(.abbreviated).hour().minute()))")
                        .font(.mono(11, weight: .medium))
                        .lineLimit(1)
                        .opacity(0.65)
                    if let price = event.priceLabel {
                        Text(price)
                            .font(.mono(11, weight: .bold))
                    }
                }
                Spacer(minLength: 8)
                Button(action: onAdd) {
                    Image(systemName: isSaved ? "checkmark" : "plus")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isSaved ? Theme.paperInk : Theme.paper)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(isSaved ? Theme.sage : Theme.paperInk))
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)
                .disabled(isSaved)
                .sensoryFeedback(.success, trigger: isSaved)
                .accessibilityLabel(isSaved ? "Saved" : "Add to lineup")
            }
            .foregroundStyle(Theme.paperInk)
            .padding(16)
            .background(Theme.paper)
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Full details for a discovered concert.
struct DiscoverDetailSheet: View {
    let event: DiscoveredEvent
    let isSaved: Bool
    let onAdd: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ZStack(alignment: .bottomLeading) {
                    AsyncImage(url: event.imageURL) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        PosterArt(color: Theme.stage, seed: event.id.hashValue)
                    }
                    .frame(height: 300)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    LinearGradient(colors: [.clear, Theme.ink], startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 4) {
                        if let genre = event.genre {
                            Text(genre.uppercased())
                                .font(.mono(11, weight: .bold))
                                .tracking(2)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Text((event.artistName ?? event.name).uppercased())
                            .font(.poster(54))
                            .lineLimit(2)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(Theme.text)
                    }
                    .padding(20)
                }

                VStack(alignment: .leading, spacing: 18) {
                    if let artist = event.artistName, artist != event.name {
                        Text(event.name)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }

                    VStack(spacing: 0) {
                        InfoRow(icon: "calendar", tint: Theme.amber, title: event.date.gnLong,
                                subtitle: event.hasTime ? event.date.gnTime : "Time to be announced", showsChevron: false)
                        Divider().overlay(Theme.line).padding(.leading, 64)
                        InfoRow(icon: "building.columns.fill", tint: Theme.sky, title: event.venueName,
                                subtitle: [event.address, event.city].filter { !$0.isEmpty }.joined(separator: ", "),
                                showsChevron: false)
                        if let price = event.priceLabel {
                            Divider().overlay(Theme.line).padding(.leading, 64)
                            InfoRow(icon: "dollarsign.circle.fill", tint: Theme.sage, title: price,
                                    subtitle: event.url == nil ? "Price range" : "Ticketmaster price range", showsChevron: false)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))

                    if let artist = event.artistName {
                        PreshowPlaylistSection(artistName: artist, title: "Listen first")
                    }

                    Button {
                        onAdd()
                        dismiss()
                    } label: {
                        Label(isSaved ? "In your lineup" : "Add to Lineup", systemImage: isSaved ? "checkmark" : "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 15)
                            .background(Capsule().fill(isSaved ? Theme.sage : Theme.stage))
                    }
                    .disabled(isSaved)

                    if let url = event.url {
                        Button {
                            openURL(url)
                        } label: {
                            Label("Buy on Ticketmaster", systemImage: "safari")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Capsule().strokeBorder(Theme.line, lineWidth: 1.5))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Theme.ink)
        .presentationDragIndicator(.visible)
    }
}
