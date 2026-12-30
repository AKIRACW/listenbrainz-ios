import Charts
import SwiftUI

/// Statistics screen.
///
/// Design notes (2026-12-30 refresh, after reviewing a list of design
/// inspiration sites): the useful, transferable principles were a clear
/// visual hierarchy with one hero number, card-like grouped sections,
/// consistent iconography, a single saturated accent against neutrals, and
/// motion that settles rather than loops. Landing-page / CTA / template
/// patterns were deliberately not carried into this native screen, and no
/// third-party assets or dependencies are used — SF Symbols only.
struct StatsView: View {
    @AppStorage("listenBrainzUsername") private var username = ""
    @State private var range: StatsRange = .allTime
    @State private var viewModel = StatsViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            controlsSection

            if let errorMessage = viewModel.errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .listRowBackground(Color.red.opacity(0.08))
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
                    ContentUnavailableView {
                        Label("No Statistics Yet", systemImage: "chart.bar")
                    } description: {
                        Text(
                            "ListenBrainz has not computed statistics for this user and time range yet. Try a longer range, or check back later."
                        )
                    } actions: {
                        Button("Load Statistics") {
                            Task { await load() }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(viewModel.isLoading)
                    }
                }
            } else if viewModel.hasLoaded {
                summarySection
                listeningActivitySection
                topArtistsSection
                topAlbumsSection
                topTracksSection
            }
        }
        .listStyle(.insetGrouped)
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
            HStack(spacing: 10) {
                Image(systemName: "person.circle")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField("ListenBrainz username", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit {
                        Task { await load() }
                    }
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
                    .frame(maxWidth: .infinity)
                } else {
                    Label("Load Statistics", systemImage: "chart.bar.fill")
                        .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.isLoading || username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        } header: {
            sectionHeader("ListenBrainz User", systemImage: "person.crop.circle")
        } footer: {
            Text("Statistics are public, so no ListenBrainz token is needed for this screen.")
        }
    }

    // MARK: - Summary hero

    /// One hero number for the selected range, on a deep-navy card that
    /// echoes the candidate app icon. Only shown when listening activity
    /// exists, so the total is never invented from partial data.
    @ViewBuilder
    private var summarySection: some View {
        if !viewModel.listeningActivity.isEmpty {
            Section {
                summaryCard
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
    }

    private var summaryCard: some View {
        let total = viewModel.listeningActivity.reduce(0) { $0 + $1.listenCount }
        let peak = viewModel.listeningActivity.max { $0.listenCount < $1.listenCount }

        return ZStack(alignment: .topTrailing) {
            // Decorative accent glow; hidden from VoiceOver.
            Circle()
                .fill(Color.accentColor.opacity(0.35))
                .frame(width: 140, height: 140)
                .offset(x: 48, y: -64)
                .accessibilityHidden(true)

            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(range.label)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.18), in: Capsule())

                    Text(total, format: .number)
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.45), value: total)

                    Text("Total Listens")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                }

                Spacer(minLength: 0)

                if let peak {
                    VStack(alignment: .trailing, spacing: 4) {
                        Label("Peak Period", systemImage: "flame.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.78))
                        Text(peak.timeRange)
                            .font(.subheadline.weight(.semibold))
                            .multilineTextAlignment(.trailing)
                            .lineLimit(2)
                        HStack(spacing: 4) {
                            Text(peak.listenCount, format: .number)
                                .monospacedDigit()
                            Text("listens")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                    }
                }
            }
            .padding(20)
        }
        .foregroundStyle(.white)
        .background(
            LinearGradient(
                colors: [Color("BrandNavy"), Color("BrandNavy").opacity(0.78)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: - Sections

    @ViewBuilder
    private var listeningActivitySection: some View {
        if !viewModel.listeningActivity.isEmpty {
            Section {
                Chart(viewModel.listeningActivity) { item in
                    BarMark(
                        x: .value("Period", item.timeRange),
                        y: .value("Listens", item.listenCount)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.accentColor, Color("BrandNavy")],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(4)
                }
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) {
                        AxisGridLine()
                        AxisValueLabel()
                    }
                }
                .frame(height: 190)
                .padding(.vertical, 6)
                .animation(
                    reduceMotion ? nil : .easeInOut(duration: 0.5),
                    value: viewModel.listeningActivity.map(\.listenCount)
                )
                .accessibilityLabel("Listening activity chart")
                .accessibilityValue(activityAccessibilityValue)
            } header: {
                sectionHeader("Listening Activity", systemImage: "waveform.path.ecg")
            }
        }
    }

    @ViewBuilder
    private var topArtistsSection: some View {
        if !viewModel.topArtists.isEmpty {
            Section {
                ForEach(Array(viewModel.topArtists.enumerated()), id: \.offset) { index, artist in
                    StatsRow(
                        rank: index + 1,
                        title: artist.artistName,
                        subtitle: nil,
                        listenCount: artist.listenCount,
                        maxListenCount: maxListenCount(in: viewModel.topArtists.map(\.listenCount)),
                        coverArtURL: nil,
                        placeholderSystemImage: "music.mic"
                    )
                }
            } header: {
                sectionHeader("Top Artists", systemImage: "music.mic")
            }
        }
    }

    @ViewBuilder
    private var topAlbumsSection: some View {
        if !viewModel.topReleaseGroups.isEmpty {
            Section {
                ForEach(Array(viewModel.topReleaseGroups.enumerated()), id: \.offset) { index, album in
                    StatsRow(
                        rank: index + 1,
                        title: album.releaseGroupName,
                        subtitle: album.artistName,
                        listenCount: album.listenCount,
                        maxListenCount: maxListenCount(in: viewModel.topReleaseGroups.map(\.listenCount)),
                        coverArtURL: album.coverArtURL,
                        placeholderSystemImage: "opticaldisc"
                    )
                }
            } header: {
                sectionHeader("Top Albums", systemImage: "opticaldisc")
            }
        }
    }

    @ViewBuilder
    private var topTracksSection: some View {
        if !viewModel.topRecordings.isEmpty {
            Section {
                ForEach(Array(viewModel.topRecordings.enumerated()), id: \.offset) { index, track in
                    StatsRow(
                        rank: index + 1,
                        title: track.trackName,
                        subtitle: trackSubtitle(for: track),
                        listenCount: track.listenCount,
                        maxListenCount: maxListenCount(in: viewModel.topRecordings.map(\.listenCount)),
                        coverArtURL: nil,
                        placeholderSystemImage: "music.note"
                    )
                }
            } header: {
                sectionHeader("Top Tracks", systemImage: "music.note.list")
            }
        }
    }

    // MARK: - Helpers

    private func maxListenCount(in counts: [Int]) -> Int {
        counts.max() ?? 1
    }

    private func sectionHeader(_ title: LocalizedStringKey, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.headline)
            .foregroundStyle(.primary)
            .textCase(nil)
    }

    private var activityAccessibilityValue: String {
        let total = viewModel.listeningActivity.reduce(0) { $0 + $1.listenCount }
        return String(localized: "\(total) listens across \(viewModel.listeningActivity.count) periods")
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
    /// Highest listen count in this section, for the relative bar.
    let maxListenCount: Int
    let coverArtURL: URL?
    let placeholderSystemImage: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var fraction: Double {
        min(1, max(0.03, Double(listenCount) / Double(max(maxListenCount, 1))))
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            rankBadge

            coverArt

            VStack(alignment: .leading, spacing: 5) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(rank == 1 ? .semibold : .regular))
                        .lineLimit(2)
                    if let subtitle {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }

                relativeBar
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 2) {
                Text(listenCount, format: .number)
                    .font(.body.weight(.semibold).monospacedDigit())
                    .contentTransition(.numericText())
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: listenCount)
                Text("listens")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var rankBadge: some View {
        ZStack {
            Circle()
                .fill(rank <= 3 ? Color.accentColor : Color.secondary.opacity(0.15))
            Text("\(rank)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(rank <= 3 ? Color.white : Color.secondary)
        }
        .frame(width: 28, height: 28)
    }

    /// Relative listen-count bar: makes the gap between ranks readable at a
    /// glance without hiding the exact number on the trailing side.
    private var relativeBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.15))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color("BrandNavy"), Color.accentColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geometry.size.width * fraction)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.5), value: fraction)
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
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
            .frame(width: 48, height: 48)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        } else {
            placeholder
                .frame(width: 48, height: 48)
        }
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color("BrandNavy"), Color.accentColor.opacity(0.85)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: placeholderSystemImage)
                .foregroundStyle(.white)
                .accessibilityHidden(true)
        }
    }
}

#Preview {
    NavigationStack {
        StatsView()
    }
}
