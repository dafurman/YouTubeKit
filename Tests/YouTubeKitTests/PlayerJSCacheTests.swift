//
//  PlayerJSCacheTests.swift
//  YouTubeKit
//

import XCTest
@testable import YouTubeKit

final class PlayerJSCacheTests: XCTestCase {

    private let playerA = URL(string: "https://www.youtube.com/s/player/aaaa/base.js")!
    private let playerB = URL(string: "https://www.youtube.com/s/player/bbbb/base.js")!

    func testGivesBackTheJSOnlyForTheSamePlayer() {
        let cache = PlayerJSCache()
        cache.store("js A", for: playerA)

        XCTAssertEqual(cache.js(for: playerA), "js A")
        XCTAssertNil(cache.js(for: playerB))
    }

    func testClearForgetsThePlayer() {
        let cache = PlayerJSCache()
        cache.store("js A", for: playerA)
        cache.clear()

        XCTAssertNil(cache.js(for: playerA))
    }

    func testConcurrentUseKeepsJSAndPlayerTogether() {
        let cache = PlayerJSCache()
        DispatchQueue.concurrentPerform(iterations: 10_000) { i in
            let (url, js) = i.isMultiple(of: 2) ? (playerA, "js A") : (playerB, "js B")
            cache.store(js, for: url)
            if let cached = cache.js(for: url) {
                XCTAssertEqual(cached, js)
            }
            if i.isMultiple(of: 7) { cache.clear() }
        }
    }
}
