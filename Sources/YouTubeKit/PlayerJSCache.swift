//
//  PlayerJSCache.swift
//  YouTubeKit
//

import Foundation

/// The last downloaded player JS and the URL it came from, shared by every `YouTube` and safe to use from any thread.
final class PlayerJSCache: @unchecked Sendable {
    private let lock = NSLock()
    private var js: String?
    private var url: URL?

    /// The cached JS, if it was downloaded from `url`.
    func js(for url: URL) -> String? {
        lock.lock()
        defer { lock.unlock() }
        return self.url == url ? js : nil
    }

    func store(_ js: String, for url: URL) {
        lock.lock()
        defer { lock.unlock() }
        self.js = js
        self.url = url
    }

    func clear() {
        lock.lock()
        defer { lock.unlock() }
        js = nil
        url = nil
    }
}
