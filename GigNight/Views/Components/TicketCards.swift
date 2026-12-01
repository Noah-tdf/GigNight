import SwiftUI

/// List row styled as a torn-off ticket stub: a colored date stub on the left, ticket stock on the right.
struct TicketStubCard: View {
    let event: Event
    private let stubWidth: CGFloat = 82

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 1) {
                Text(event.date.gnMonth)
                    .font(.mono(11, weight: .bold))
                    .tracking(1.5)
                Text(event.date.gnDay)
                    .font(.poster(46))
                    .monospacedDigit()
                Text(event.date.gnWeekday)
                    .font(.mono(10, weight: .semibold))
                    .tracking(1.2)
                    .opacity(0.65)
            }
            .foregroundStyle(Theme.paperInk)
            .frame(width: stubWidth)
            .frame(maxHeight: .infinity)
            .background(event.color.saturation(event.isUpcoming ? 1 : 0.45))

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.displayName.uppercased())
                            .font(.poster(27))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        if let subtitle = event.subtitle {
                            Text(subtitle)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)
                                .opacity(0.6)
                        }
                    }
                    Spacer(minLength: 0)
                    if event.artworkData != nil {
                        ArtworkBackdrop(data: event.artworkData, color: event.color, seed: event.seed, tint: 0)
                            .frame(width: 40, height: 40)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                            .saturation(event.isUpcoming ? 1 : 0.4)
                    } else if event.ticketImage != nil {
                        Image(systemName: "ticket.fill")
                            .font(.system(size: 12, weight: .bold))
                            .opacity(0.35)
                            .padding(.top, 4)
                    }
                }

                Spacer(minLength: 6)

                HStack(spacing: 5) {
                    Image(systemName: "mappin")
                        .font(.system(size: 10, weight: .bold))
                    Text(event.venueLine)
                        .font(.mono(11, weight: .medium))
                        .lineLimit(1)
                }
                .opacity(0.7)

                Spacer(minLength: 8)

                HStack {
                    StatusPill(status: event.status, onPaper: true)
                    Spacer()
                    if event.status == .attended, event.rating > 0 {
                        RatingStars(rating: event.rating)
                    } else if event.ticketPrice > 0 {
                        Text(Money.string(event.ticketPrice))
                            .font(.mono(13, weight: .bold))
                    }
                }
            }
            .foregroundStyle(Theme.paperInk)
            .padding(.leading, 18)
            .padding(.trailing, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.paper)
        }
        .frame(height: 134)
        .clipShape(TicketShape(axis: .vertical, notchOffset: stubWidth))
        .overlay(alignment: .leading) {
            Perforation(axis: .vertical)
                .stroke(Theme.paperInk.opacity(0.35), style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
                .frame(width: 2)
                .padding(.vertical, 13)
                .offset(x: stubWidth - 1)
        }
        .contentShape(TicketShape(axis: .vertical, notchOffset: stubWidth))
    }
}

/// The big "next up" poster card on the Lineup screen.
struct NextShowHero: View {
    let event: Event

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            ArtworkBackdrop(data: event.artworkData, color: event.color, seed: event.seed)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.35), location: 0),
                    .init(color: .clear, location: 0.3),
                    .init(color: .black.opacity(0.8), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    tag("NEXT UP")
                    Spacer()
                    LiveCountdown(date: event.date)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.black.opacity(0.45)))
                }

                Spacer()

                Text(event.displayName.uppercased())
                    .font(.poster(72))
                    .lineLimit(2)
                    .minimumScaleFactor(0.45)
                    .multilineTextAlignment(.leading)

                if let subtitle = event.subtitle {
                    Text(subtitle)
                        .font(.system(size: 16, weight: .semibold))
                        .opacity(0.8)
                        .padding(.top, 2)
                }

                HStack(spacing: 16) {
                    Label(event.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute()),
                          systemImage: "calendar")
                    Label(event.venue?.name ?? "Venue TBA", systemImage: "mappin.and.ellipse")
                        .lineLimit(1)
                }
                .font(.system(size: 13, weight: .semibold))
                .padding(.top, 12)
            }
            .foregroundStyle(Theme.paper)
            .padding(22)
        }
        .frame(height: 400)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white.opacity(0.08)))
    }

    private func tag(_ text: String) -> some View {
        Text(text)
            .font(.mono(11, weight: .bold))
            .tracking(1.8)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(.black.opacity(0.4)))
    }
}

/// Full ticket shown on the event detail screen.
struct TicketDetailsStub: View {
    let event: Event
    private let stubHeight: CGFloat = 92

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("ADMIT ONE")
                        .font(.mono(10, weight: .bold))
                        .tracking(2.5)
                    Spacer()
                    StatusPill(status: event.status, onPaper: true)
                }

                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 16) {
                    GridRow {
                        field("Date", event.date.gnShort)
                        field("Doors", event.date.gnTime)
                    }
                    GridRow {
                        field("Venue", event.venue?.name ?? "TBA")
                            .gridCellColumns(2)
                    }
                }

                HStack(alignment: .top, spacing: 0) {
                    field("Sec", event.section)
                    field("Row", event.row)
                    field("Seat", event.seat)
                    field("Paid", event.ticketPrice > 0 ? Money.string(event.ticketPrice) : "")
                }
            }
            .padding(22)

            Perforation(axis: .horizontal)
                .stroke(Theme.paperInk.opacity(0.3), style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
                .frame(height: 2)
                .padding(.horizontal, 20)

            HStack(spacing: 18) {
                Barcode(seed: event.seed)
                    .frame(height: 42)
                VStack(alignment: .trailing, spacing: 2) {
                    Text("NO.")
                        .font(.mono(9, weight: .semibold))
                        .opacity(0.5)
                    Text(event.ticketNumber)
                        .font(.mono(13, weight: .bold))
                }
                .fixedSize()
            }
            .padding(.horizontal, 22)
            .frame(height: stubHeight - 2)
        }
        .foregroundStyle(Theme.paperInk)
        .background(Theme.paper)
        .clipShape(TicketShape(axis: .horizontal, notchOffset: -stubHeight, notchRadius: 12, cornerRadius: 22))
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(.mono(9, weight: .semibold))
                .tracking(1.5)
                .opacity(0.5)
            Text(value.isEmpty ? "—" : value)
                .font(.mono(15, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Three-step progress control: Interested → Got Tickets → Went.
struct StatusTrack: View {
    @Binding var status: EventStatus

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(EventStatus.allCases) { step in
                if step.order > 0 {
                    Capsule()
                        .fill(step.order <= status.order ? step.color : Theme.raised)
                        .frame(height: 3)
                        .padding(.top, 20)
                        .padding(.horizontal, -14)
                }
                node(step)
            }
        }
        .sensoryFeedback(.selection, trigger: status)
        .animation(.snappy(duration: 0.35), value: status)
    }

    private func node(_ step: EventStatus) -> some View {
        let reached = step.order <= status.order
        let current = step == status
        return Button {
            status = step
        } label: {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(reached ? step.color : Theme.raised)
                    Image(systemName: step.symbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(reached ? Theme.ink : Theme.textTertiary)
                }
                .frame(width: 42, height: 42)
                .overlay(
                    Circle()
                        .strokeBorder(step.color.opacity(current ? 0.5 : 0), lineWidth: 2)
                        .padding(-6)
                )
                Text(step.short.uppercased())
                    .font(.mono(10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(current ? Theme.text : Theme.textTertiary)
            }
            .frame(width: 92)
        }
        .buttonStyle(.plain)
    }
}
