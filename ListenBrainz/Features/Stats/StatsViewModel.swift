import Foundation
import Observation

@MainActor
@Observable
final class StatsViewModel {
    private(set) var listeningActivity: [ListeningActivityItem] = []
    private(set) var topArtists: [TopArtist] = []
    private(set) var topReleaseGroups: [TopReleaseGroup] = []
    private(set) var topRecordings: [TopRecording] = []

    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var errorMessage: String?

    private let api: ListenBrainzAPI

    init(api: ListenBrainzAPI = ListenBrainzAPI()) {
        self.api = api
    }

    /// True after a successful load that produced no statistics at all
    /// (for example, HTTP 204 from every endpoint).
    var isEmpty: Bool {
        hasLoaded
            && listeningActivity.isEmpty
            && topArtists.isEmpty
            && topReleaseGroups.isEmpty
            && topRecordings.isEmpty
    }

    func load(username: String, range: StatsRange) async {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUsername.isEmpty else {
            errorMessage = ListenBrainzAPIError.invalidUsername.errorDescription
            return
        }
        guard !isLoading else { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            // Fetch sequentially rather than in parallel: ListenBrainz asks
            // clients to stay at or below one request per second, and four
            // small sequential requests are fast enough for this screen.
            let activity = try await api.listeningActivity(username: trimmedUsername, range: range)
            let artists = try await api.topArtists(username: trimmedUsername, range: range)
            let releaseGroups = try await api.topReleaseGroups(username: trimmedUsername, range: range)
            let recordings = try await api.topRecordings(username: trimmedUsername, range: range)

            listeningActivity = activity ?? []
            topArtists = artists ?? []
            topReleaseGroups = releaseGroups ?? []
            topRecordings = recordings ?? []
            hasLoaded = true
        } catch is CancellationError {
            // The view went away or a refresh was superseded; keep prior data.
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}
