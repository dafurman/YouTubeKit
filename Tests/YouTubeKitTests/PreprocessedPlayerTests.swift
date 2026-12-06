//
//  PreprocessedPlayerTests.swift
//  YouTubeKit
//
//  Needs the network: it loads a real watch page and player.
//

import XCTest
@testable import YouTubeKit

#if canImport(JavaScriptCore)
@available(iOS 15.0, watchOS 8.0, tvOS 15.0, macOS 12.0, *)
final class PreprocessedPlayerTests: XCTestCase {

    private final class MemoryStore: PreprocessedPlayerStore, @unchecked Sendable {
        private let lock = NSLock()
        private var players: [String: String] = [:]
        private var saves = 0
        var keys: [String] { lock.withLock { Array(players.keys) } }
        var saveCount: Int { lock.withLock { saves } }
        func preprocessedPlayer(forKey key: String) -> String? { lock.withLock { players[key] } }
        func save(_ preprocessedPlayer: String, forKey key: String) { lock.withLock { players[key] = preprocessedPlayer; saves += 1 } }
    }

    override func tearDown() {
        PreprocessedPlayer.store = nil
        super.tearDown()
    }

    func testPreprocessingFillsTheStoreForTheVideosPlayerAndStreamsUseIt() async throws {
        let store = MemoryStore()
        PreprocessedPlayer.store = store

        let before = try await YouTube(videoID: "aqz-KE-bpKQ").hasPreprocessedPlayer
        XCTAssertFalse(before)

        try await YouTube(videoID: "aqz-KE-bpKQ").preprocessPlayer()
        XCTAssertEqual(store.keys.count, 1)

        let youTube = YouTube(videoID: "aqz-KE-bpKQ")
        let after = try await youTube.hasPreprocessedPlayer
        XCTAssertTrue(after)
        let streams = try await youTube.streams
        XCTAssertFalse(streams.isEmpty)
        XCTAssertEqual(store.saveCount, 1, "streams preprocessed again instead of using the store")
    }

    func testWithoutAStoreNothingIsPreprocessed() async throws {
        let youTube = YouTube(videoID: "aqz-KE-bpKQ")
        let has = try await youTube.hasPreprocessedPlayer
        XCTAssertFalse(has)
    }
}
#endif
