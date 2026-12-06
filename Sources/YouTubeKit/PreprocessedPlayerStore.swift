//
//  PreprocessedPlayerStore.swift
//  YouTubeKit
//

import Foundation
#if canImport(CryptoKit)
import CryptoKit
#endif

/// Keeps the signature solver's preprocessed player script between solves, and between processes if it saves to disk.
///
/// The first solve for a player parses the whole player JS into a syntax tree inside JavaScriptCore, which peaks at
/// about 150 MB. A solve from the preprocessed script skips that parse and peaks far lower, which matters in
/// memory-limited processes such as app extensions.
public protocol PreprocessedPlayerStore: Sendable {
    /// The preprocessed script saved for `key`, if any.
    func preprocessedPlayer(forKey key: String) -> String?
    /// Saves a preprocessed script for `key`, the player JS it was made from.
    func save(_ preprocessedPlayer: String, forKey key: String)
    /// Whether a preprocessed script is saved for `key`. The default reads it; override to check more cheaply.
    func containsPreprocessedPlayer(forKey key: String) -> Bool
}

public extension PreprocessedPlayerStore {
    func containsPreprocessedPlayer(forKey key: String) -> Bool {
        preprocessedPlayer(forKey: key) != nil
    }
}

public enum PreprocessedPlayer {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var _store: (any PreprocessedPlayerStore)?

    /// Where solves look for, and save, preprocessed players. Nil (the default) preprocesses on every solve.
    public static var store: (any PreprocessedPlayerStore)? {
        get { lock.lock(); defer { lock.unlock() }; return _store }
        set { lock.lock(); defer { lock.unlock() }; _store = newValue }
    }

    /// Names a player JS in the store.
    static func key(for playerJS: String) -> String {
#if canImport(CryptoKit)
        SHA256.hash(data: Data(playerJS.utf8)).map { String(format: "%02x", $0) }.joined()
#else
        "\(playerJS.utf8.count)-\(playerJS.prefix(64).hashValue)"
#endif
    }
}

#if canImport(JavaScriptCore)
@available(iOS 13.0, watchOS 6.0, tvOS 13.0, macOS 10.15, *)
extension YouTube {
    /// Whether `PreprocessedPlayer.store` holds the preprocessed player for this video's player JS, so solving its
    /// signatures skips the costly parse. Loads the watch page and player JS (both reused by `streams`).
    public var hasPreprocessedPlayer: Bool {
        get async throws {
            guard let store = PreprocessedPlayer.store else { return false }
            return store.containsPreprocessedPlayer(forKey: PreprocessedPlayer.key(for: try await js))
        }
    }

    /// Preprocesses this video's player JS into `PreprocessedPlayer.store`, unless it is already there, so later
    /// solves for the same player (in this process or another sharing the store) skip the parse. Does nothing
    /// without a store. Peaks as high as a first solve, so run it where memory is plentiful.
    public func preprocessPlayer() async throws {
        guard let store = PreprocessedPlayer.store else { return }
        let js = try await js
        guard !store.containsPreprocessedPlayer(forKey: PreprocessedPlayer.key(for: js)) else { return }
        try autoreleasepool {
            try SignatureSolver(js: js).preprocess(into: store)
        }
    }
}
#endif
