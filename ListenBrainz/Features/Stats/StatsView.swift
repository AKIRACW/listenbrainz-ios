import Charts
import SwiftUI

struct StatsView: View {
    @AppStorage("listenBrainzUsername") private var username = ""
    @State private var range: StatsRange = .allTime
    @State private var viewModel = StatsViewModel()

    var body: some View {
        List {
            controlsSection

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
            }

            if viewModel.isLoading && !viewModel.hasLoaded {
                Section {
                    HStack(spacing: 12) {
                        ProgressView()
                        Text("Loading statistics…")
                            .foregroundStyle(.secondary)
                    }
                }
            } else if viewModel.isEmpty {
                Section {
                    ContentUnavailableView(
                        "No Statistics Yet",
                        systemImage: "chart.bar",
                        description: Text(
                            "ListenBrainz has not computed statistics for this user and time range yet. "
                                + "Try a longer range, or check back later."
                        )
                    )
                }
            } else if viewModel.hasLoaded {
                listeningActivitySection
                topArtistsSection
                topAlbumsSection
                topTracksSection
            }
        }
        .navigationTitle("Statistics")
        .refreshable {
            await load()
        }
        .task {
            if !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !viewModel.hasLoaded {
                await load()
            }
        }
    }

    // MARK: - Controls

    private var controlsSection: some View {
        Section {
            TextField("ListenBrainz username", text: $username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit {
                    Task { await load() }
                }

            Picker("Time Range", selection: $range) {
                ForEach(StatsRange.allCases) { range in
                    Text(range.label).tag(range)
                }
            }

            Button {
                Task { await load() }
            } label: {
                if viewModel.isLoading {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Loading…")
                    }
                } else {
                    Label("Load Statistics", systemImage: "chart.bar.fill")
                }
            }
            .disabled(viewModel.isLoading || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } header: {
            Text("ListenBrainz User")
        } footer: {
            Text("Statistics are public, so no ListenBrainz token is needed for this screen.")
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var listeningActivitySection: some View {
        if !viewModel.listeningActivity.isEmpty {
            Section("Listening Activity") {
                Chart(viewModel.listeningActivity) { item in
                    BarMark(
                        x: .value("Period", item.timeRange),
                        y: .value("Listens", item.listenCount)
                    )
                    .foregroundStyle(.tint)
                }
                .chartXAxis(.hidden)
                .frame(height: 180)
                .accessibilityLabel("Listening activity chart")
                .accessibilityValue(activityAccessibilityValue)
            }
        }
    }

    @ViewBuilder
    private var topArtistsSection: some View {
        if !viewModel.topArtists.isEmpty {
            Section("Top Artists") {
                ForEach(Array(viewModel.topArtists.enumerated()), id: \.offset) { index, artist in
                    StatsRow(
                        rank: index + 1,
                        title: artist.artistName,
                        subtitle: nil,
                        listenCount: artist.listenCount,
                        coverArtURL: nil,
                        placeholderSystemImage: "music.mic"
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var topAlbumsSection: some View {
        if !viewModel.topReleaseGroups.isEmpty {
            Section("Top Albums") {
                ForEach(Array(viewModel.topReleaseGroups.enumerated()), id: \.offset) { index, album in
                    StatsRow(
                        rank: index + 1,
                        title: album.releaseGroupName,
                        subtitle: album.artistName,
                        listenCount: album.listenCount,
                        coverArtURL: album.coverArtURL,
                        placeholderSystemImage: "opticaldisc"
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var topTracksSection: some View {
        if !viewModel.topRecordings.isEmpty {
            Section("Top Tracks") {
                ForEach(Array(viewModel.topRecordings.enumerated()), id: \.offset) { index, track in
                    StatsRow(
                        rank: index + 1,
                        title: track.trackName,
                        subtitle: trackSubtitle(for: track),
                        listenCount: track.listenCount,
                        coverArtURL: nil,
                        placeholderSystemImage: "music.note"
                    )
                }
            }
        }
    }

    // MARK: - Helpers

    private var activityAccessibilityValue: String {
        let total = viewModel.listeningActivity.reduce(0) { $0 + $1.listenCount }
        return "\(total) listens across \(viewModel.listeningActivity.count) periods"
    }

    private func trackSubtitle(for track: TopRecording) -> String {
        if let releaseName = track.releaseName {
            "\(track.artistName) · \(releaseName)"
        } else {
            track.artistName
        }
    }

    private func load() async {
        await viewModel.load(username: username, range: range)
    }
}

// MARK: - Row

private struct StatsRow: View {
    let rank: Int
    let title: String
    let subtitle: String?
    let listenCount: Int
    let coverArtURL: URL?
    let placeholderSystemImage: String

    var body: some View {
        HStack(spacing: 12) {
            Text("\(rank)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 24, alignment: .trailing)

            coverArt

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(listenCount, format: .number)
                    .font(.body.monospacedDigit())
                Text("listens")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var coverArt: some View {
        if let coverArtURL {
            AsyncImage(url: coverArtURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                default:
                    placeholder
                }
            }
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 6))
        } else {
            placeholder
                .frame(width: 44, height: 44)
        }
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.secondary.opacity(0.15))
            Image(systemName: placeholderSystemImage)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    NavigationStack {
        StatsView()
    }
}
