import SwiftUI
import SwiftData
import PhotosUI

struct EventDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Bindable var event: Event
    @State private var viewModel = EventDetailViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PosterHeader(color: event.color, seed: event.seed, imageData: event.artworkData, height: 480) {
                    headerContent
                }

                VStack(alignment: .leading, spacing: 32) {
                    StatusTrack(status: $event.status)
                        .frame(maxWidth: .infinity)

                    TicketDetailsStub(event: event)

                    if let forecast = viewModel.forecast {
                        ForecastCard(forecast: forecast, date: event.date)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }

                    lineupSection

                    if let artist = event.artist, event.isUpcoming {
                        PreshowPlaylistSection(artistName: artist.name, tint: event.color)
                    }

                    crewSection
                    ticketSection
                    planSection

                    if event.status == .attended || !event.isUpcoming {
                        MemoriesSection(event: event, viewModel: viewModel)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 48)
            }
        }
        .scrollIndicators(.hidden)
        .background(Theme.ink.ignoresSafeArea())
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit Show", systemImage: "pencil") { viewModel.showingEditor = true }
                    Button("Share Ticket", systemImage: "square.and.arrow.up") { viewModel.showingShare = true }
                    Button("Add to Calendar", systemImage: "calendar.badge.plus") { viewModel.showingCalendar = true }
                    if let url = event.venue?.mapsURL {
                        Button("Directions", systemImage: "arrow.triangle.turn.up.right.diamond") { openURL(url) }
                    }
                    Divider()
                    Button("Delete Show", systemImage: "trash", role: .destructive) { viewModel.confirmingDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                }
            }
        }
        .animation(.snappy, value: event.status)
        .animation(.snappy, value: viewModel.forecast)
        .task(id: event.venue?.id) { await viewModel.loadForecast(for: event) }
        .onChange(of: event.statusRaw) { _, _ in viewModel.syncReminder(for: event) }
        .onChange(of: event.reminderMinutes) { _, _ in viewModel.syncReminder(for: event) }
        .onChange(of: viewModel.ticketPickerItem) { _, _ in
            Task { await viewModel.attachTicket(to: event) }
        }
        .sheet(isPresented: $viewModel.showingEditor) {
            EventEditorView(event: event)
        }
        .sheet(isPresented: $viewModel.showingShare) {
            ShareTicketSheet(event: event)
        }
        .sheet(isPresented: $viewModel.showingCalendar) {
            CalendarEventSheet(event: event) { viewModel.showingCalendar = false }
                .ignoresSafeArea()
        }
        .fullScreenCover(item: $viewModel.viewer) { item in
            PhotoViewer(image: item.image)
        }
        .confirmationDialog("Delete this show?", isPresented: $viewModel.confirmingDelete, titleVisibility: .visible) {
            Button("Delete Show", role: .destructive) {
                viewModel.delete(event, context: context, dismiss: dismiss)
            }
        } message: {
            Text("Its ticket, photos and notes will be removed too.")
        }
    }

    // MARK: Sections

    private var headerContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Group {
                if event.isUpcoming, event.daysAway <= 60 {
                    LiveCountdown(date: event.date)
                } else {
                    Text(event.countdownLabel)
                        .font(.mono(11, weight: .bold))
                        .tracking(1.8)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(.black.opacity(0.45)))

            Text(event.displayName.uppercased())
                .font(.poster(80))
                .lineLimit(2)
                .minimumScaleFactor(0.4)
                .shadow(color: .black.opacity(0.3), radius: 12, y: 4)

            if let subtitle = event.subtitle {
                Text(subtitle)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
            }

            HStack(spacing: 16) {
                Label(event.date.gnLong, systemImage: "calendar")
                Label(event.date.gnTime, systemImage: "clock")
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Theme.textSecondary)
            .padding(.top, 2)
        }
        .foregroundStyle(Theme.text)
    }

    @ViewBuilder
    private var lineupSection: some View {
        if event.artist != nil || event.venue != nil {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel("Lineup")
                VStack(spacing: 0) {
                    if let artist = event.artist {
                        NavigationLink(value: artist) {
                            InfoRow(
                                icon: "music.mic",
                                tint: artist.color,
                                title: artist.name,
                                subtitle: [artist.genre, "\(artist.events.count) shows saved"]
                                    .filter { !$0.isEmpty }.joined(separator: " · ")
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    if event.artist != nil, event.venue != nil {
                        Divider().overlay(Theme.line).padding(.leading, 64)
                    }
                    if let venue = event.venue {
                        NavigationLink(value: venue) {
                            InfoRow(
                                icon: "building.columns.fill",
                                tint: Theme.sky,
                                title: venue.name,
                                subtitle: venue.fullAddress.isEmpty ? nil : venue.fullAddress
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
            }
        }
    }

    private var crewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("The crew")
            if event.companions.isEmpty {
                Button {
                    viewModel.showingEditor = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "person.badge.plus")
                        Text("Going solo — add friends")
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                }
                .buttonStyle(.plain)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(event.companions, id: \.self) { name in
                        HStack(spacing: 8) {
                            Text(String(name.prefix(1)).uppercased())
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundStyle(Theme.ink)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(event.color))
                            Text(name)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.text)
                        }
                        .padding(.leading, 4)
                        .padding(.trailing, 14)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Theme.surface))
                        .overlay(Capsule().strokeBorder(Theme.line))
                    }
                }
            }
        }
    }

    private var ticketSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Ticket")
            if let data = event.ticketImage {
                DataThumbnail(data: data, maxPixel: 1000)
                    .frame(height: 210)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .onTapGesture { viewModel.openPhoto(data) }
                    .overlay(alignment: .topTrailing) {
                        Menu {
                            PhotosPicker(selection: $viewModel.ticketPickerItem, matching: .images) {
                                Label("Replace", systemImage: "photo")
                            }
                            Button("Remove", systemImage: "trash", role: .destructive) {
                                withAnimation { event.ticketImage = nil }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .padding(12)
                    }
            } else {
                PhotosPicker(selection: $viewModel.ticketPickerItem, matching: .images) {
                    HStack(spacing: 14) {
                        Image(systemName: "ticket")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Theme.stage)
                            .frame(width: 48, height: 48)
                            .background(Circle().fill(Theme.stage.opacity(0.14)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Attach your ticket")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.text)
                            Text("A screenshot or photo, ready at the door")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var planSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel("Plan")
            VStack(spacing: 0) {
                if event.isUpcoming {
                    Menu {
                        Picker("Reminder", selection: $event.reminderMinutes) {
                            ForEach(ReminderOption.allCases) { option in
                                Text(option.label).tag(option.rawValue)
                            }
                        }
                    } label: {
                        InfoRow(
                            icon: "bell.fill",
                            tint: Theme.amber,
                            title: "Reminder",
                            value: ReminderOption(rawValue: event.reminderMinutes)?.label ?? "Custom",
                            showsChevron: false
                        )
                    }
                    .buttonStyle(.plain)
                    divider
                }

                Button {
                    viewModel.showingCalendar = true
                } label: {
                    InfoRow(icon: "calendar.badge.plus", tint: Theme.sky, title: "Add to Calendar")
                }
                .buttonStyle(.plain)

                divider
                Button {
                    viewModel.showingShare = true
                } label: {
                    InfoRow(icon: "square.and.arrow.up.fill", tint: Color(hex: "E86AA6"), title: "Share Ticket",
                            subtitle: "A story-ready image of your ticket")
                }
                .buttonStyle(.plain)

                if let url = event.venue?.mapsURL {
                    divider
                    Button {
                        openURL(url)
                    } label: {
                        InfoRow(icon: "arrow.triangle.turn.up.right.diamond.fill", tint: Theme.sage,
                                title: "Directions", value: event.venue?.name)
                    }
                    .buttonStyle(.plain)
                }

                if let link = event.externalURL.flatMap(URL.init(string:)) {
                    divider
                    Button {
                        openURL(link)
                    } label: {
                        InfoRow(icon: "safari.fill", tint: Color(hex: "3FA7FF"), title: "View on Ticketmaster")
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
        }
    }

    private var divider: some View {
        Divider().overlay(Theme.line).padding(.leading, 64)
    }
}
