import SwiftUI
import SwiftData
import Charts

struct StatsView: View {
    @Query(sort: \Event.date) private var events: [Event]

    private var viewModel: StatsViewModel { StatsViewModel(events: events) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header

                    let vm = viewModel
                    if vm.isEmpty {
                        ContentUnavailableView(
                            "No stats yet",
                            systemImage: "chart.bar.xaxis",
                            description: Text("Save a few shows and your live-music history will chart itself here.")
                        )
                        .padding(.top, 60)
                    } else {
                        heroTicket(vm)

                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            StatBlock(label: "Artists seen", value: "\(vm.artistsSeen)")
                            StatBlock(label: "Venues", value: "\(vm.venuesVisited)")
                            StatBlock(label: "Spent on tickets", value: Money.compact(vm.totalSpent))
                            StatBlock(label: "Avg rating", value: vm.averageRatingText)
                        }

                        ChartCard(title: "Shows per year", caption: "Every saved show, by where it stands") {
                            Chart(vm.perYear) { item in
                                BarMark(
                                    x: .value("Year", String(item.year)),
                                    y: .value("Shows", item.count)
                                )
                                .foregroundStyle(by: .value("Status", item.status.title))
                                .cornerRadius(4)
                            }
                            .chartForegroundStyleScale(
                                domain: EventStatus.allCases.map(\.title),
                                range: EventStatus.allCases.map(\.color)
                            )
                            .chartLegend(position: .bottom, alignment: .leading, spacing: 14)
                            .chartYAxis {
                                AxisMarks(position: .leading) { _ in
                                    AxisGridLine().foregroundStyle(Theme.line)
                                    AxisValueLabel().foregroundStyle(Theme.textTertiary)
                                }
                            }
                            .chartXAxis {
                                AxisMarks { _ in
                                    AxisValueLabel().font(.mono(11, weight: .semibold)).foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .frame(height: 220)
                        }

                        if !vm.topArtists.isEmpty {
                            ChartCard(title: "Most-seen artists", caption: "Shows you actually went to") {
                                Chart(vm.topArtists) { artist in
                                    BarMark(
                                        x: .value("Shows", artist.count),
                                        y: .value("Artist", artist.name)
                                    )
                                    .foregroundStyle(Color(hex: artist.colorHex))
                                    .cornerRadius(6)
                                    .annotation(position: .trailing, alignment: .leading, spacing: 6) {
                                        Text("\(artist.count)")
                                            .font(.mono(12, weight: .bold))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                .chartXAxis(.hidden)
                                .chartYAxis {
                                    AxisMarks { _ in
                                        AxisValueLabel()
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(Theme.text)
                                    }
                                }
                                .frame(height: CGFloat(vm.topArtists.count) * 42 + 8)
                            }
                        }

                        if !vm.spendByYear.isEmpty {
                            ChartCard(title: "Money on tickets", caption: vm.spendCaption) {
                                Chart(vm.spendByYear) { item in
                                    BarMark(
                                        x: .value("Year", String(item.year)),
                                        y: .value("Spent", item.amount)
                                    )
                                    .foregroundStyle(
                                        LinearGradient(colors: [Theme.stage, Theme.stage.opacity(0.45)],
                                                       startPoint: .top, endPoint: .bottom)
                                    )
                                    .cornerRadius(6)
                                    .annotation(position: .top, spacing: 4) {
                                        Text(Money.compact(item.amount))
                                            .font(.mono(10, weight: .bold))
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                .chartYAxis(.hidden)
                                .chartXAxis {
                                    AxisMarks { _ in
                                        AxisValueLabel().font(.mono(11, weight: .semibold)).foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                .frame(height: 190)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background(Theme.ink.ignoresSafeArea())
            .statusBarFade()
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("YOUR LIFE IN LIVE MUSIC")
                .font(.mono(11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(Theme.textTertiary)
            Text("STATS")
                .font(.poster(48))
                .foregroundStyle(Theme.text)
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private func heroTicket(_ vm: StatsViewModel) -> some View {
        let stub: CGFloat = 110
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text("SHOWS ATTENDED")
                    .font(.mono(10, weight: .bold))
                    .tracking(2)
                    .opacity(0.6)
                Text("\(vm.attended.count)")
                    .font(.poster(110))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.vertical, -10)
                if let firstYear = vm.firstYear {
                    Text("Since \(String(firstYear))")
                        .font(.mono(12, weight: .semibold))
                        .opacity(0.6)
                }
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Theme.paper)

            VStack(spacing: 14) {
                miniStat(value: vm.bookedCount, label: "BOOKED")
                miniStat(value: vm.wishlistCount, label: "WISHLIST")
            }
            .frame(width: stub)
            .frame(maxHeight: .infinity)
            .background(Theme.stage)
        }
        .foregroundStyle(Theme.paperInk)
        .frame(height: 190)
        .clipShape(TicketShape(axis: .vertical, notchOffset: -stub, notchRadius: 11, cornerRadius: 22))
        .overlay(alignment: .trailing) {
            Perforation(axis: .vertical)
                .stroke(Theme.paperInk.opacity(0.4), style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
                .frame(width: 2)
                .padding(.vertical, 14)
                .offset(x: -stub + 1)
        }
    }

    private func miniStat(value: Int, label: String) -> some View {
        VStack(spacing: 0) {
            Text("\(value)")
                .font(.poster(40))
            Text(label)
                .font(.mono(9, weight: .bold))
                .tracking(1.4)
                .opacity(0.7)
        }
    }
}

private struct ChartCard<Content: View>: View {
    let title: String
    let caption: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title.uppercased())
                    .font(.poster(24))
                    .foregroundStyle(Theme.text)
                Text(caption)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.textSecondary)
            }
            content
        }
        .cardStyle(padding: 18)
        .padding(.top, 6)
    }
}
