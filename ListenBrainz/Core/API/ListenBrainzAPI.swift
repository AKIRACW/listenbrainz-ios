import Foundation

enum ListenBrainzAPIError: LocalizedError, Sendable {
    case invalidUsername
    case userNotFound(username: String)
    case http(statusCode: Int)
    case transport(underlyingDescription: String)
    case decoding(underlyingDescription: String)

    var errorDescription: String? {
        switch self {
        case .invalidUsername:
            String(localized: "Enter a ListenBrainz username first.")
        case .userNotFound(let username):
            String(localized: "No ListenBrainz user named “\(username)” was found.")
        case .http(let statusCode):
            String(localized: "ListenBrainz returned an unexpected response (HTTP \(statusCode)).")
        case .transport(let description):
            String(localized: "Could not reach ListenBrainz. \(description)")
        case .decoding(let description):
            String(localized: "Could not read the statistics returned by ListenBrainz. \(description)")
        }
    }
}

/// Minimal client for the public ListenBrainz statistics endpoints.
///
/// Statistics are public, so no user token is needed for these requests.
/// ListenBrainz asks clients to make at most one request per second and to
/// send a descriptive `User-Agent`. Callers should therefore fetch sections
/// sequentially (as `StatsViewModel` does) instead of firing parallel bursts.
struct ListenBrainzAPI: Sendable {
    static let userAgent = "listenbrainz-ios/0.1.0 (https://github.com/AKIRACW/listenbrainz-ios)"

    private let baseURL: URL
    private let session: URLSession

    init(
        baseURL: URL = URL(string: "https://api.listenbrainz.org/1") ?? URL(fileURLWithPath: "/"),
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.session = session
    }

    // MARK: - Statistics
    //
    // Each method returns `nil` when the API answers HTTP 204, which means
    // statistics have not been computed for that user/range yet. That is an
    // empty state for the UI, not an error.

    func topArtists(username: String, range: StatsRange, count: Int = 25) async throws -> [TopArtist]? {
        let response: TopArtistsResponse? = try await fetchStats(
            username: username,
            endpoint: "artists",
            range: range,
            count: count
        )
        return response?.payload.artists
    }

    func topReleaseGroups(username: String, range: StatsRange, count: Int = 25) async throws -> [TopReleaseGroup]? {
        let response: TopReleaseGroupsResponse? = try await fetchStats(
            username: username,
            endpoint: "release-groups",
            range: range,
            count: count
        )
        return response?.payload.releaseGroups
    }

    func topRecordings(username: String, range: StatsRange, count: Int = 25) async throws -> [TopRecording]? {
        let response: TopRecordingsResponse? = try await fetchStats(
            username: username,
            endpoint: "recordings",
            range: range,
            count: count
        )
        return response?.payload.recordings
    }

    func listeningActivity(username: String, range: StatsRange) async throws -> [ListeningActivityItem]? {
        let response: ListeningActivityResponse? = try await fetchStats(
            username: username,
            endpoint: "listening-activity",
            range: range,
            count: nil
        )
        return response?.payload.listeningActivity
    }

    // MARK: - Request plumbing

    private func fetchStats<Response: Decodable & Sendable>(
        username: String,
        endpoint: String,
        range: StatsRange,
        count: Int?
    ) async throws -> Response? {
        let trimmedUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedUsername.isEmpty else {
            throw ListenBrainzAPIError.invalidUsername
        }

        var queryItems = [URLQueryItem(name: "range", value: range.rawValue)]
        if let count {
            queryItems.append(URLQueryItem(name: "count", value: String(count)))
        }

        let url = try makeURL(
            pathComponents: ["stats", "user", trimmedUsername, endpoint],
            queryItems: queryItems
        )

        var request = URLRequest(url: url)
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw ListenBrainzAPIError.transport(underlyingDescription: error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ListenBrainzAPIError.http(statusCode: -1)
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                return try JSONDecoder().decode(Response.self, from: data)
            } catch {
                throw ListenBrainzAPIError.decoding(underlyingDescription: error.localizedDescription)
            }
        case 204:
            // Statistics not computed yet for this user/range.
            return nil
        case 404:
            throw ListenBrainzAPIError.userNotFound(username: trimmedUsername)
        default:
            throw ListenBrainzAPIError.http(statusCode: httpResponse.statusCode)
        }
    }

    private func makeURL(pathComponents: [String], queryItems: [URLQueryItem]) throws -> URL {
        var components = URLComponents()
        components.scheme = baseURL.scheme
        components.host = baseURL.host
        components.port = baseURL.port

        let basePath = baseURL.path == "/" ? "" : baseURL.path
        let encodedComponents = pathComponents.map { component in
            component.addingPercentEncoding(withAllowedCharacters: .urlPathComponentAllowed) ?? component
        }
        components.percentEncodedPath = ([basePath] + encodedComponents).joined(separator: "/")
        components.queryItems = queryItems

        guard let url = components.url else {
            throw ListenBrainzAPIError.invalidUsername
        }
        return url
    }
}

private extension CharacterSet {
    /// Characters allowed unescaped inside a single URL path component.
    static let urlPathComponentAllowed: CharacterSet = {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return allowed
    }()
}
