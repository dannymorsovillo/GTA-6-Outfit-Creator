//
//  ViceCityPagingTests.swift
//  GTA 6 Outfit CreatorTests
//
//  Checks that the API repository follows `links.next_cursor` across pages,
//  using a fake URLProtocol so no real requests (or quota) are used.
//

import Foundation
import Testing
@testable import GTA_6_Outfit_Creator

/// Serves canned responses keyed by the request's `cursor` query item ("" = first page).
final class StubURLProtocol: URLProtocol {
    nonisolated(unsafe) static var pages: [String: (status: Int, body: String)] = [:]
    nonisolated(unsafe) static var requestedURLs: [URL] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let url = request.url!
        Self.requestedURLs.append(url)
        let cursor = URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "cursor" }?.value ?? ""
        let page = Self.pages[cursor] ?? (404, "{}")
        let response = HTTPURLResponse(url: url, statusCode: page.status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(page.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@MainActor
@Suite(.serialized)
struct ViceCityPagingTests {

    private func makeRepository(pages: [String: (status: Int, body: String)]) -> ViceCityOutfitRepository {
        StubURLProtocol.pages = pages
        StubURLProtocol.requestedURLs = []
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [StubURLProtocol.self]
        return ViceCityOutfitRepository(apiKey: "test", session: URLSession(configuration: config))
    }

    private static func page(_ ids: [String], next: String?) -> String {
        let items = ids.map { #"{"id":"outfit.\#($0)","name":"\#($0)","attributes":{}}"# }
        let cursor = next.map { "\"\($0)\"" } ?? "null"
        return #"{"data":[\#(items.joined(separator: ","))],"links":{"next_cursor":\#(cursor)}}"#
    }

    @Test func followsCursorsUntilLastPage() async throws {
        let repository = makeRepository(pages: [
            "": (200, Self.page(["a", "b"], next: "c1")),
            "c1": (200, Self.page(["c", "d"], next: "c2")),
            "c2": (200, Self.page(["e"], next: nil)),
        ])

        let outfits = try await repository.fetchOutfits()

        #expect(outfits.map(\.id) == ["outfit.a", "outfit.b", "outfit.c", "outfit.d", "outfit.e"])
        #expect(StubURLProtocol.requestedURLs.count == 3)
        let firstQuery = URLComponents(url: StubURLProtocol.requestedURLs[0], resolvingAgainstBaseURL: false)?.queryItems
        #expect(firstQuery?.contains(URLQueryItem(name: "limit", value: "200")) == true)
    }

    @Test func singlePageWithoutLinksMakesOneRequest() async throws {
        let repository = makeRepository(pages: [
            "": (200, #"{"data":[{"id":"outfit.a","name":"a","attributes":{}}]}"#),
        ])

        let outfits = try await repository.fetchOutfits()

        #expect(outfits.count == 1)
        #expect(StubURLProtocol.requestedURLs.count == 1)
    }

    @Test func stopsWhenServerRepeatsTheSameCursor() async throws {
        let repository = makeRepository(pages: [
            "": (200, Self.page(["a"], next: "loop")),
            "loop": (200, Self.page(["a"], next: "loop")),
        ])

        let outfits = try await repository.fetchOutfits()

        #expect(outfits.map(\.id) == ["outfit.a"])  // duplicate dropped
        #expect(StubURLProtocol.requestedURLs.count == 2)
    }

    @Test func errorOnLaterPageFailsTheFetch() async throws {
        let repository = makeRepository(pages: [
            "": (200, Self.page(["a"], next: "c1")),
            "c1": (429, "{}"),
        ])

        await #expect(throws: ViceCityAPIError.self) {
            try await repository.fetchOutfits()
        }
    }
}
