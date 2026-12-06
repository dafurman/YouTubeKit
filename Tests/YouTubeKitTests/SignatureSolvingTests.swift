//
//  SignatureSolvingTests.swift
//  YouTubeKit
//

import XCTest
@testable import YouTubeKit

#if canImport(JavaScriptCore)
final class SignatureSolvingTests: XCTestCase {

    /// A player that would make any real solve throw, so a test passing with it proves no solver ran.
    private let unsolvablePlayer = "this is not a player"

    func testNothingToSolveSkipsTheSolver() throws {
        let response = try Extraction.solveSignatures(SignatureSolver.SolveRequest(nInputs: [], sigInputs: []), js: unsolvablePlayer)
        XCTAssertEqual(response.nMap, [:])
        XCTAssertEqual(response.sigMap, [:])
    }

    func testSomethingToSolveRunsTheSolver() {
        XCTAssertThrowsError(try Extraction.solveSignatures(SignatureSolver.SolveRequest(nInputs: ["abc"], sigInputs: []), js: unsolvablePlayer))
    }

    func testOneRequestCoversEveryClientsChallengesOnce() throws {
        let json = #"""
        [
            {"adaptiveFormats": [
                {"itag": 137, "mimeType": "video/mp4", "url": "https://example.com/v?n=shared"},
                {"itag": 140, "mimeType": "audio/mp4", "signatureCipher": "s=cipherA&sp=sig&url=https%3A%2F%2Fexample.com%2Fa%3Fn%3Dshared"}
            ]},
            {"adaptiveFormats": [
                {"itag": 248, "mimeType": "video/webm", "url": "https://example.com/v?n=other"},
                {"itag": 251, "mimeType": "audio/webm", "url": "https://example.com/a?signature=done"}
            ]},
            {"adaptiveFormats": [
                {"itag": 18, "mimeType": "video/mp4", "url": "https://example.com/p"}
            ]}
        ]
        """#
        let manifests = try JSONDecoder().decode([InnerTube.StreamingData].self, from: Data(json.utf8)).map(Extraction.applyDescrambler)

        let request = Extraction.signatureRequest(for: manifests)

        XCTAssertEqual(request, SignatureSolver.SolveRequest(nInputs: ["shared", "other"], sigInputs: ["cipherA"]))
    }
}
#endif
