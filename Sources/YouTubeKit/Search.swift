//
//  Search.swift
//  YouTubeKit
//

import Foundation

/// Searching YouTube for videos, through InnerTube's search like the web client's search page.
@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
public enum YouTubeSearch {

    /// One video on a search page.
    public struct Video: Sendable, Hashable {
        public let videoID: String
        public let title: String
        /// The channel's name as the search page shows it.
        public let channel: String
        /// e.g. "24:10"; nil for a live stream or a premiere that hasn't started.
        public let lengthText: String?
        /// Live now, or a live stream or premiere still to come.
        public let isLive: Bool
        /// A Short (its page is under `/shorts/`).
        public let isShort: Bool
    }

    /// The videos the first page of a search for `query` lists, in YouTube's order. Only videos: channels, playlists
    /// and shelves (Shorts, "People also watched") are left out. Throws `YouTubeKitError.extractError` when YouTube
    /// answers with an error or a page this can't read, so a changed page isn't taken for one with no videos.
    public static func videos(matching query: String) async throws -> [Video] {
        let innerTube = InnerTube(client: .web, signatureTimestamp: nil, ytcfg: Extraction.YtCfg(VISITOR_DATA: nil, INNERTUBE_CONTEXT: nil, WEB_PLAYER_CONTEXT_CONFIGS: nil))
        let response = try await innerTube.search(query: query, params: InnerTube.SearchResponse.videosOnly)
        guard let videos = response.videos else { throw YouTubeKitError.extractError }
        return videos
    }
}

@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
extension InnerTube {

    /// The parts of a search response that list videos. An entry that can't be decoded is skipped, so a new kind of
    /// entry doesn't break the search.
    struct SearchResponse: Decodable {
        /// The search page's "Type: Video" filter.
        static let videosOnly = "EgIQAQ=="

        let contents: Contents?

        struct Contents: Decodable {
            let twoColumnSearchResultsRenderer: TwoColumn?
        }

        struct TwoColumn: Decodable {
            let primaryContents: Primary?
        }

        struct Primary: Decodable {
            let sectionListRenderer: SectionList?
        }

        struct SectionList: Decodable {
            let contents: [Lenient<Section>]?
        }

        struct Section: Decodable {
            let itemSectionRenderer: ItemSection?
        }

        struct ItemSection: Decodable {
            let contents: [Lenient<Entry>]?
        }

        struct Entry: Decodable {
            let videoRenderer: VideoRenderer?
        }

        struct VideoRenderer: Decodable {
            let videoId: String
            let title: Text?
            let ownerText: Text?
            let longBylineText: Text?
            let lengthText: Text?
            let badges: [Lenient<Badge>]?
            let upcomingEventData: Upcoming?
            let navigationEndpoint: Endpoint?
        }

        struct Text: Decodable {
            let simpleText: String?
            let runs: [Run]?

            struct Run: Decodable {
                let text: String
            }

            var string: String? {
                simpleText ?? runs.map { $0.map(\.text).joined() }
            }
        }

        struct Badge: Decodable {
            let metadataBadgeRenderer: Renderer?

            struct Renderer: Decodable {
                let style: String?
            }
        }

        struct Upcoming: Decodable {}

        struct Endpoint: Decodable {
            let commandMetadata: CommandMetadata?

            struct CommandMetadata: Decodable {
                let webCommandMetadata: WebCommandMetadata?
            }

            struct WebCommandMetadata: Decodable {
                let url: String?
            }
        }

        /// Decodes a value, or nil where it doesn't decode.
        struct Lenient<Value: Decodable>: Decodable {
            let value: Value?

            init(from decoder: Decoder) throws {
                value = try? Value(from: decoder)
            }
        }

        /// The page's videos, in order; nil when the page has no list of results where one is expected.
        var videos: [YouTubeSearch.Video]? {
            guard let sections = contents?.twoColumnSearchResultsRenderer?.primaryContents?.sectionListRenderer?.contents else { return nil }
            let entries = sections.compactMap(\.value?.itemSectionRenderer?.contents).joined()
            return entries.compactMap(\.value?.videoRenderer).compactMap { renderer in
                guard let title = renderer.title?.string, !title.isEmpty else { return nil }
                let isLiveNow = renderer.badges?.contains { $0.value?.metadataBadgeRenderer?.style == "BADGE_STYLE_TYPE_LIVE_NOW" } ?? false
                let path = renderer.navigationEndpoint?.commandMetadata?.webCommandMetadata?.url ?? ""
                return YouTubeSearch.Video(
                    videoID: renderer.videoId,
                    title: title,
                    channel: (renderer.ownerText ?? renderer.longBylineText)?.string ?? "",
                    lengthText: renderer.lengthText?.string,
                    isLive: isLiveNow || renderer.upcomingEventData != nil,
                    isShort: path.hasPrefix("/shorts/")
                )
            }
        }
    }
}
