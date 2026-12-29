import XCTest
@testable import ListenBrainz

final class StatisticsDecodingTests: XCTestCase {
    func testTopArtistsDecodingWithMissingAndEmptyMBIDs() throws {
        let json = """
        {
          "payload": {
            "artists": [
              {
                "artist_mbid": "11111111-1111-1111-1111-111111111111",
                "artist_name": "Example Artist",
                "listen_count": 42
              },
              {
                "artist_name": "Unmatched Artist",
                "listen_count": 7
              },
              {
                "artist_mbid": "",
                "artist_name": "Empty MBID Artist",
                "listen_count": 3
              }
            ],
            "range": "all_time",
            "user_id": "example"
          }
        }
        """

        let response = try JSONDecoder().decode(TopArtistsResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.payload.artists.count, 3)
        XCTAssertEqual(response.payload.artists[0].artistMBID, "11111111-1111-1111-1111-111111111111")
        XCTAssertEqual(response.payload.artists[0].listenCount, 42)
        XCTAssertNil(response.payload.artists[1].artistMBID)
        XCTAssertNil(response.payload.artists[2].artistMBID)
    }

    func testTopReleaseGroupsDecodingAndCoverArtURL() throws {
        let json = """
        {
          "payload": {
            "release_groups": [
              {
                "artist_mbids": ["11111111-1111-1111-1111-111111111111", ""],
                "artist_name": "Example Artist",
                "caa_id": 123456789,
                "caa_release_mbid": "22222222-2222-2222-2222-222222222222",
                "listen_count": 20,
                "release_group_mbid": "33333333-3333-3333-3333-333333333333",
                "release_group_name": "Example Album"
              },
              {
                "artist_name": "No Cover Artist",
                "caa_id": null,
                "caa_release_mbid": "",
                "listen_count": 5,
                "release_group_name": "No Cover Album"
              }
            ],
            "range": "month",
            "user_id": "example"
          }
        }
        """

        let response = try JSONDecoder().decode(TopReleaseGroupsResponse.self, from: Data(json.utf8))
        let first = try XCTUnwrap(response.payload.releaseGroups.first)
        let second = try XCTUnwrap(response.payload.releaseGroups.last)

        XCTAssertEqual(first.artistMBIDs, ["11111111-1111-1111-1111-111111111111"])
        XCTAssertEqual(first.caaID, "123456789")
        XCTAssertEqual(
            first.coverArtURL?.absoluteString,
            "https://coverartarchive.org/release/22222222-2222-2222-2222-222222222222/123456789-250.jpg"
        )
        XCTAssertTrue(second.artistMBIDs.isEmpty)
        XCTAssertNil(second.caaID)
        XCTAssertNil(second.caaReleaseMBID)
        XCTAssertNil(second.releaseGroupMBID)
        XCTAssertNil(second.coverArtURL)
    }

    func testTopRecordingsDecodingWithMissingOptionalFields() throws {
        let json = """
        {
          "payload": {
            "recordings": [
              {
                "artist_mbids": ["11111111-1111-1111-1111-111111111111"],
                "artist_name": "Example Artist",
                "listen_count": 12,
                "recording_mbid": "44444444-4444-4444-4444-444444444444",
                "release_mbid": "55555555-5555-5555-5555-555555555555",
                "release_name": "Example Album",
                "track_name": "Example Track"
              },
              {
                "artist_name": "Unmatched Artist",
                "listen_count": 2,
                "release_name": "",
                "track_name": "Unmatched Track"
              }
            ],
            "range": "week",
            "user_id": "example"
          }
        }
        """

        let response = try JSONDecoder().decode(TopRecordingsResponse.self, from: Data(json.utf8))
        let first = try XCTUnwrap(response.payload.recordings.first)
        let second = try XCTUnwrap(response.payload.recordings.last)

        XCTAssertEqual(first.trackName, "Example Track")
        XCTAssertEqual(first.releaseName, "Example Album")
        XCTAssertTrue(second.artistMBIDs.isEmpty)
        XCTAssertNil(second.recordingMBID)
        XCTAssertNil(second.releaseMBID)
        XCTAssertNil(second.releaseName)
    }

    func testListeningActivityDecoding() throws {
        let json = """
        {
          "payload": {
            "listening_activity": [
              {
                "from_ts": 1704067200,
                "listen_count": 10,
                "time_range": "Monday",
                "to_ts": 1704153600
              },
              {
                "from_ts": 1704153600,
                "listen_count": 0,
                "time_range": "Tuesday",
                "to_ts": 1704240000
              }
            ],
            "range": "week",
            "user_id": "example"
          }
        }
        """

        let response = try JSONDecoder().decode(ListeningActivityResponse.self, from: Data(json.utf8))

        XCTAssertEqual(response.payload.listeningActivity.count, 2)
        XCTAssertEqual(response.payload.listeningActivity[0].timeRange, "Monday")
        XCTAssertEqual(response.payload.listeningActivity[0].listenCount, 10)
        XCTAssertEqual(response.payload.listeningActivity[1].fromTimestamp, 1704153600)
    }
}
