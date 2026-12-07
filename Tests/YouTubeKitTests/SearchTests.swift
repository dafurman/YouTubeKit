//
//  SearchTests.swift
//  YouTubeKit
//

import XCTest
@testable import YouTubeKit

final class SearchTests: XCTestCase {

    /// Cut down from a real web search response: a video, a live stream, a premiere, a Short, a Shorts shelf, a
    /// channel and an entry that doesn't decode.
    private let response = """
    {
      "contents": { "twoColumnSearchResultsRenderer": { "primaryContents": { "sectionListRenderer": { "contents": [
        { "itemSectionRenderer": { "contents": [
          { "videoRenderer": {
              "videoId": "jNQXAC9IVRw",
              "title": { "runs": [{ "text": "Me at the " }, { "text": "zoo" }] },
              "ownerText": { "runs": [{ "text": "jawed" }] },
              "lengthText": { "simpleText": "0:19" },
              "badges": [{ "metadataBadgeRenderer": { "style": "BADGE_STYLE_TYPE_SIMPLE" } }],
              "navigationEndpoint": { "commandMetadata": { "webCommandMetadata": { "url": "/watch?v=jNQXAC9IVRw" } } }
          } },
          { "videoRenderer": {
              "videoId": "jfKfPfyJRdk",
              "title": { "runs": [{ "text": "lofi hip hop radio" }] },
              "longBylineText": { "runs": [{ "text": "Lofi Girl" }] },
              "badges": [{ "metadataBadgeRenderer": { "style": "BADGE_STYLE_TYPE_LIVE_NOW" } }]
          } },
          { "videoRenderer": {
              "videoId": "premiere123",
              "title": { "simpleText": "Coming soon" },
              "ownerText": { "runs": [{ "text": "Studio" }] },
              "upcomingEventData": { "startTime": "1767225600" }
          } },
          { "videoRenderer": {
              "videoId": "short123456",
              "title": { "simpleText": "A Short" },
              "ownerText": { "runs": [{ "text": "Shorts Maker" }] },
              "lengthText": { "simpleText": "0:31" },
              "navigationEndpoint": { "commandMetadata": { "webCommandMetadata": { "url": "/shorts/short123456" } } }
          } },
          { "reelShelfRenderer": { "title": { "simpleText": "Shorts" } } },
          { "channelRenderer": { "channelId": "UC4QobU6STFB0P71PMvOGN5A" } },
          { "videoRenderer": { "title": 42 } }
        ] } },
        { "continuationItemRenderer": { "trigger": "CONTINUATION_TRIGGER_ON_ITEM_SHOWN" } }
      ] } } } }
    }
    """

    func testSearchResponseListsVideosInOrder() throws {
        let decoded = try JSONDecoder().decode(InnerTube.SearchResponse.self, from: Data(response.utf8))
        let videos = try XCTUnwrap(decoded.videos)

        XCTAssertEqual(videos.map(\.videoID), ["jNQXAC9IVRw", "jfKfPfyJRdk", "premiere123", "short123456"])
        XCTAssertEqual(videos[0], YouTubeSearch.Video(videoID: "jNQXAC9IVRw", title: "Me at the zoo", channel: "jawed", lengthText: "0:19", isLive: false, isShort: false))
        XCTAssertEqual(videos[1].channel, "Lofi Girl")
        XCTAssertEqual(videos.map(\.isLive), [false, true, true, false])
        XCTAssertEqual(videos.map(\.isShort), [false, false, false, true])
    }

    func testUnexpectedResponseIsNotAnEmptyPage() throws {
        let moved = try JSONDecoder().decode(InnerTube.SearchResponse.self, from: Data(#"{ "contents": { "sectionListRenderer": {} } }"#.utf8))
        XCTAssertNil(moved.videos)

        XCTAssertThrowsError(try JSONDecoder().decode(InnerTube.SearchResponse.self, from: Data(#"{ "contents": { "twoColumnSearchResultsRenderer": 1 } }"#.utf8)))
    }

    func testPageWithoutVideosIsEmpty() throws {
        let empty = #"{ "contents": { "twoColumnSearchResultsRenderer": { "primaryContents": { "sectionListRenderer": { "contents": [] } } } } }"#
        let decoded = try JSONDecoder().decode(InnerTube.SearchResponse.self, from: Data(empty.utf8))

        XCTAssertEqual(decoded.videos, [])
    }
}
