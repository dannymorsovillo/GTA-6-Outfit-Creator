//
//  ViceCityClient.swift
//  GTA 6 Outfit Creator
//
//  Shared HTTP code for every vice-city.app collection: the API key header,
//  status-code errors and cursor paging. The repositories (outfits, stores)
//  only say which collection to read and how to turn its DTOs into app models.
//

import Foundation

struct ViceCityClient {
    /// Public demo key from the API docs: no account needed, but only the first 5 results.
    /// Plans (https://vice-city.app/developers): Free = 5 requests/day, 25 per page;
    /// Developer = 1,000 requests/day, 200 per page.
    static let demoAPIKey = "vc_demo"

    let apiKey: String
    var session: URLSession = .shared
    var baseURL = URL(string: "https://vice-city.app/api/v1")!
    /// Results per request. 200 is the Developer plan's maximum; Free and demo keys
    /// are capped lower by the server (25 and 5), which just returns fewer per page.
    var pageSize = 200
    /// Safety stop so a server bug that keeps sending a cursor can't loop forever
    /// or burn through the daily request quota.
    var maxPages = 20

    /// Reads `ViceCityAPIKey` from Info.plist if set, otherwise falls back to the demo key.
    static func fromBundle(_ bundle: Bundle = .main) -> ViceCityClient {
        let key = bundle.object(forInfoDictionaryKey: "ViceCityAPIKey") as? String
        let usable = key.flatMap { $0.isEmpty ? nil : $0 } ?? demoAPIKey
        return ViceCityClient(apiKey: usable)
    }

    /// Fetches every page of a collection (e.g. "outfits") by following `links.next_cursor`.
    /// Entries seen twice are dropped, using `id` to tell them apart.
    func fetchAll<Item: Decodable>(
        _ collection: String,
        query: [URLQueryItem] = [],
        id: (Item) -> String
    ) async throws -> [Item] {
        var items: [Item] = []
        var seenIDs = Set<String>()
        var cursor: String?

        for _ in 0..<maxPages {
            let page: ViceCityListResponse<Item> = try await fetchPage(collection, query: query, cursor: cursor)
            for item in page.data where seenIDs.insert(id(item)).inserted {
                items.append(item)
            }
            guard let next = page.links?.nextCursor, !next.isEmpty, next != cursor else { break }
            cursor = next
        }
        return items
    }

    private func fetchPage<Item: Decodable>(
        _ collection: String,
        query: [URLQueryItem],
        cursor: String?
    ) async throws -> ViceCityListResponse<Item> {
        var components = URLComponents(
            url: baseURL.appending(path: collection),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "lang", value: "en"),
            URLQueryItem(name: "limit", value: String(pageSize)),
        ] + query
        if let cursor {
            components.queryItems?.append(URLQueryItem(name: "cursor", value: cursor))
        }

        var request = URLRequest(url: components.url!)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")

        let (data, response) = try await session.data(for: request)
        try Self.validate(response)
        return try JSONDecoder().decode(ViceCityListResponse<Item>.self, from: data)
    }

    private static func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        switch http.statusCode {
        case 200..<300: return
        case 401, 403: throw ViceCityAPIError.invalidKey
        case 429: throw ViceCityAPIError.rateLimited
        default: throw ViceCityAPIError.http(status: http.statusCode)
        }
    }
}

enum ViceCityAPIError: LocalizedError {
    case invalidKey
    case rateLimited
    case http(status: Int)

    var errorDescription: String? {
        switch self {
        case .invalidKey: "The vice-city.app API key was rejected."
        case .rateLimited: "Daily API limit reached. It resets at 00:00 UTC."
        case .http(let status): "The outfit server returned an error (\(status))."
        }
    }
}
