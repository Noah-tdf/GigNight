import SwiftUI

/// "Pre-show playlist": the artist's popular songs from iTunes with tap-to-play 30-second previews.
struct PreshowPlaylistSection: View {
    let artistName: String
    var title = "Pre-show playlist"
    var tint: Color = Theme.stage

    @State private var viewModel = ArtistMediaViewModel()
    private var player = PreviewPlayer.shared

    init(artistName: String, title: String = "Pre-show playlist", tint: Color = Theme.stage) {
        self.artistName = artistName
        self.title = title
        self.tint = tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionLabel(title)
                Spacer()
                Text("PREVIEWS VIA ITUNES")
                    .font(.mono(9, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(Theme.textTertiary)
            }

            Group {
                switch viewModel.state {
                case .idle, .loading:
                    VStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { _ in placeholderRow }
                    }
                case .loaded(let tracks):
                    VStack(spacing: 0) {
                        ForEach(Array(tracks.enumerated()), id: \.element.id) { index, track in
                            if index > 0 { Divider().overlay(Theme.line).padding(.leading, 70) }
                            row(track, number: index + 1)
                        }
                    }
                case .empty:
                    message("No previews found for \(artistName).")
                case .failed(let error):
                    message(error)
                }
            }
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.surface))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Theme.line))
        }
        .task(id: artistName) { await viewModel.load(artistName: artistName) }
        .onDisappear { player.stop() }
    }

    private func row(_ track: ITunesTrack, number: Int) -> some View {
        let playing = player.isPlaying(track)
        let current = player.currentTrackID == track.id
        return Button {
            player.toggle(track)
        } label: {
            HStack(spacing: 14) {
                AsyncImage(url: track.artworkURL(size: 200)) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    Theme.raised
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay {
                    if current {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(.black.opacity(0.45))
                        EqualizerBars(color: .white, isAnimating: playing)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.trackName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(current ? tint : Theme.text)
                        .lineLimit(1)
                    Text(track.collectionName ?? track.artistName)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Image(systemName: playing ? "pause.fill" : "play.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(current ? Theme.ink : Theme.text)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(current ? tint : Theme.raised))
                    .contentTransition(.symbolEffect(.replace))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .light), trigger: playing)
        .accessibilityLabel("\(playing ? "Pause" : "Play") \(track.trackName)")
    }

    private var placeholderRow: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 9).fill(Theme.raised).frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(Theme.raised).frame(width: 140, height: 10)
                Capsule().fill(Theme.raised).frame(width: 90, height: 8)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .redacted(reason: .placeholder)
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(Theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
    }
}
