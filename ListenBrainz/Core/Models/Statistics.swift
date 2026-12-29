import Foundation

// MARK: - Response envelopes
//
// The statistics endpoints wrap their data in a `payload` object, e.g.
// `{ "payload": { "artists": [ ... ], "user_id": "...", "range": "all_time" } }`.

struct TopArtistsResponse: Decodable, Sendable {
    let payload: Payload

    struct Payload: Decodable, Sendable {
        let artists: [TopArtist]
        let range: String?

        enum CodingKeys: String, CodingKey {
            case artists
            case range
        }
    }
}

struct TopReleaseGroupsResponse: Decodable, Sendable {
    let payload: Payload

    struct Payload: Decodable, Sendable {
        let releaseGroups: [TopReleaseGroup]
        let range: String?

        enum CodingKeys: String, CodingKey {
            case releaseGroups = "release_groups"
            case range
        }
    }
}

struct TopRecordingsResponse: Decodable, Sendable {
    let payload: Payload

    struct Payload: Decodable, Sendable {
        let recordings: [TopRecording]
        let range: String?

        enum CodingKeys: String, CodingKey {
            case recordings
            case range
        }
    }
}

struct ListeningActivityResponse: Decodable, Sendable {
    let payload: Payload

    struct Payload: Decodable, Sendable {
        let listeningActivity: [ListeningActivityItem]
        let range: String?

        enum CodingKeys: String, CodingKey {
            case listeningActivity = "listening_activity"
            case range
        }
    }
}

// MARK: - Items
//
// MBID fields are optional in the API: they may be missing, `null`, or an
// empty string when a listen could not be matched to MusicBrainz. The custom
// decoders below normalise all of those cases to `nil` (or an empty array).

struct TopArtist: Decodable, Identifiable, Sendable {
    let artistMBID: String?
    let artistName: String
    let listenCount: Int

    var id: String { artistMBID ?? artistName }

    enum CodingKeys: String, CodingKey {
        case artistMBID = "artist_mbid"
        case artistName = "artist_name"
        case listenCount = "listen_count"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        artistMBID = try container.decodeOptionalNonEmptyString(forKey: .artistMBID)
        artistName = try container.decode(String.self, forKey: .artistName)
        listenCount = try container.decode(Int.self, forKey: .listenCount)
    }
}

struct TopReleaseGroup: Decodable, Identifiable, Sendable {
    let artistMBIDs: [String]
    let artistName: String
    /// Cover Art Archive image ID. The API returns this as a number, but it is
    /// stored as a string because it is only used to build a URL.
    let caaID: String?
    let caaReleaseMBID: String?
    let listenCount: Int
    let releaseGroupMBID: String?
    let releaseGroupName: String

    var id: String { releaseGroupMBID ?? "\(releaseGroupName)-\(artistName)" }

    /// Cover Art Archive thumbnail, e.g.
    /// `https://coverartarchive.org/release/{caa_release_mbid}/{caa_id}-250.jpg`
    var coverArtURL: URL? {
        guard let caaID, let caaReleaseMBID else { return nil }
        return URL(string: "https://coverartarchive.org/release/\(caaReleaseMBID)/\(caaID)-250.jpg")
    }

    enum CodingKeys: String, CodingKey {
        case artistMBIDs = "artist_mbids"
        case artistName = "artist_name"
        case caaID = "caa_id"
        case caaReleaseMBID = "caa_release_mbid"
        case listenCount = "listen_count"
        case releaseGroupMBID = "release_group_mbid"
        case releaseGroupName = "release_group_name"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        artistMBIDs = try container.decodeNonEmptyStrings(forKey: .artistMBIDs)
        artistName = try container.decode(String.self, forKey: .artistName)
        caaID = try container.decodeOptionalIDString(forKey: .caaID)
        caaReleaseMBID = try container.decodeOptionalNonEmptyString(forKey: .caaReleaseMBID)
        listenCount = try container.decode(Int.self, forKey: .listenCount)
        releaseGroupMBID = try container.decodeOptionalNonEmptyString(forKey: .releaseGroupMBID)
        releaseGroupName = try container.decode(String.self, forKey: .releaseGroupName)
    }
}

struct TopRecording: Decodable, Identifiable, Sendable {
    let artistMBIDs: [String]
    let artistName: String
    let listenCount: Int
    let recordingMBID: String?
    let releaseMBID: String?
    let releaseName: String?
    let trackName: String

    var id: String { recordingMBID ?? "\(trackName)-\(artistName)" }

    enum CodingKeys: String, CodingKey {
        case artistMBIDs = "artist_mbids"
        case artistName = "artist_name"
        case listenCount = "listen_count"
        case recordingMBID = "recording_mbid"
        case releaseMBID = "release_mbid"
        case releaseName = "release_name"
        case trackName = "track_name"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        artistMBIDs = try container.decodeNonEmptyStrings(forKey: .artistMBIDs)
        artistName = try container.decode(String.self, forKey: .artistName)
        listenCount = try container.decode(Int.self, forKey: .listenCount)
        recordingMBID = try container.decodeOptionalNonEmptyString(forKey: .recordingMBID)
        releaseMBID = try container.decodeOptionalNonEmptyString(forKey: .releaseMBID)
        releaseName = try container.decodeOptionalNonEmptyString(forKey: .releaseName)
        trackName = try container.decode(String.self, forKey: .trackName)
    }
}

struct ListeningActivityItem: Decodable, Identifiable, Sendable {
    let fromTimestamp: Int
    let listenCount: Int
    /// Human-readable label for the bucket, e.g. "Monday" or "January 2026".
    let timeRange: String
    let toTimestamp: Int

    var id: Int { fromTimestamp }

    enum CodingKeys: String, CodingKey {
        case fromTimestamp = "from_ts"
        case listenCount = "listen_count"
        case timeRange = "time_range"
        case toTimestamp = "to_ts"
    }
}

// MARK: - Decoding helpers

extension KeyedDecodingContainer {
    /// Decodes an optional string, treating missing, `null`, and empty or
    /// whitespace-only values as `nil`.
    func decodeOptionalNonEmptyString(forKey key: Key) throws -> String? {
        guard let value = try decodeIfPresent(String.self, forKey: key) else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Decodes an optional array of strings, dropping empty entries.
    /// Missing or `null` becomes an empty array.
    func decodeNonEmptyStrings(forKey key: Key) throws -> [String] {
        let values = try decodeIfPresent([String?].self, forKey: key) ?? []
        return values.compactMap { value in
            guard let value else { return nil }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }

    /// Decodes an ID that the API may send as a number or a string.
    func decodeOptionalIDString(forKey key: Key) throws -> String? {
        if let number = try? decode(Int64.self, forKey: key) {
            return String(number)
        }
        return try decodeOptionalNonEmptyString(forKey: key)
    }
}
