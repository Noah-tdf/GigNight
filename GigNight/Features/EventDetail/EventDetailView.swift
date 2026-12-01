import SwiftUI
import SwiftData
import PhotosUI

struct EventDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Bindable var event: Event

    @State private var showingEditor = false
    @State private var showingCalendar = false
    @State private var confirmingDelete = false
    @State private var ticketPickerItem: PhotosPickerItem?
    @State private var viewer: ViewerImage?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PosterHeader(color: event.color, seed: event.seed, height: 470) {
                    headerContent
                }

                VStack(alignment: .leading, spacing: 32) {
                    StatusTrack(status: $event.status)
                        .frame(maxWidth: .infinity)

                    TicketDetailsStub(event: event)

                    lineupSection
                    crewSection
                    ticketSection
                    planSection

                    if event.status == .attended || !event.isUpcoming {
                        MemoriesSection(event: event) { viewer = ViewerImage(image: $0) }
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
                    Button("Edit Show", systemImage: "pencil") { showingEditor = true }
                    Button("Add to Calendar", systemImage: "calendar.badge.plus") { showingCalendar = true }
                    if let url = event.venue?.mapsURL {
                        Button("Directions", systemImage: "arrow.triangle.turn.up.right.diamond") { openURL(url) }
                    }
                    Divider()
                    Button("Delete Show", systemImage: "trash", role: .destructive) { confirmingDelete = true }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 16, weight: .bold))
                }
            }
        }
        .animation(.snappy, value: event.status)
        .onChange(of: event.statusRaw) { _, _ in
            Task { await ReminderService.sync(event) }
        }
        .onChange(of: event.reminderMinutes) { _, _ in
            Task { await ReminderService.sync(event) }
        }
        .onChange(of: ticketPickerItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    withAnimation { event.ticketImage = ImageTools.compressedJPEG(from: data) }
                }
                ticketPickerItem = nil
            }
        }
        .sheet(isPresented: $showingEditor) {
            EventEditorView(event: event)
        }
        .sheet(isPresented: $showingCalendar) {
            CalendarEventSheet(event: event) { showingCalendar = false }
                .ignoresSafeArea()
        }
        .fullScreenCover(item: $viewer) { item in
            PhotoViewer(image: item.image)
        }
        .confirmationDialog("Delete this show?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete Show", role: .destructive, action: delete)
        } message: {
            Text("Its ticket, photos and notes will be removed too.")
        }
    }

    // MARK: Sections

    private var headerContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(event.countdownLabel)
                .font(.mono(11, weight: .bold))
                .tracking(1.8)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(.black.opacity(0.4)))

            Text(event.displayName.uppercased())
                .font(.poster(80))
                .lineLimit(2)
                .minimumScaleFactor(0.4)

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
                    showingEditor = true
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
                    .onTapGesture {
                        if let image = UIImage(data: data) { viewer = ViewerImage(image: image) }
                    }
                    .overlay(alignment: .topTrailing) {
                        Menu {
                            PhotosPicker(selection: $ticketPickerItem, matching: .images) {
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
                PhotosPicker(selection: $ticketPickerItem, matching: .images) {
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
                    Divider().overlay(Theme.line).padding(.leading, 64)
                }

                Button {
                    showingCalendar = true
                } label: {
                    InfoRow(icon: "calendar.badge.plus", tint: Theme.sky, title: "Add to Calendar")
                }
                .buttonStyle(.plain)

                if let url = event.venue?.mapsURL {
                    Divider().overlay(Theme.line).padding(.leading, 64)
                    Button {
                        openURL(url)
                    } label: {
                        InfoRow(icon: "arrow.triangle.turn.up.right.diamond.fill", tint: Theme.sage,
                                title: "Directions", value: event.venue?.name)
                    }
                    .buttonStyle(.plain)
                }
            }
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
        }
    }

    private func delete() {
        let target = event
        dismiss()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            EventActions.delete(target, in: context)
        }
    }
}
