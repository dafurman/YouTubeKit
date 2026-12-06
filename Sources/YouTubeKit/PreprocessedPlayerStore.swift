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
}

public enum PreprocessedPlayer {
    /// Where solves look for, and save, preprocessed players. Nil (the default) preprocesses on every solve.
    nonisolated(unsafe) public static var store: (any PreprocessedPlayerStore)?

    /// Names a player JS in the store.
    static func key(for playerJS: String) -> String {
#if canImport(CryptoKit)
        SHA256.hash(data: Data(playerJS.utf8)).map { String(format: "%02x", $0) }.joined()
#else
        "\(playerJS.utf8.count)-\(playerJS.prefix(64).hashValue)"
#endif
    }
}
