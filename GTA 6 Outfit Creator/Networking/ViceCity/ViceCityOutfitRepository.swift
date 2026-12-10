//
//  ViceCityOutfitRepository.swift
//  GTA 6 Outfit Creator
//
//  The vice-city.app implementation of `OutfitRepository`.
//

import Foundation

struct ViceCityOutfitRepository: OutfitRepository {
    /// Public demo key from the API docs: no account needed, but only the first 5 results.
    static let demoAPIKey = "vc_demo"

    let apiKey: String
    var session: URLSession = .shared
    var baseURL = URL(string: "https://vice-city.app/api/v1")!

    /// Reads `ViceCityAPIKey` from Info.plist if set, otherwise falls back to the demo key.
    static func fromBundle(_ bundle: Bundle = .main) -> ViceCityOutfitRepository {
        let key = bundle.object(forInfoDictionaryKey: "ViceCityAPIKey") as? String
        let usable = key.flatMap { $0.isEmpty ? nil : $0 } ?? demoAPIKey
        return ViceCityOutfitRepository(apiKey: usable)
    }

    func fetchOutfits() async throws -> [Outfit] {
        var components = URLComponents(
            url: baseURL.appending(path: "outfits"),
            resolvingAgainstBaseURL: false
        )!
        components.queryItems = [
            URLQueryItem(name: "lang", value: "en"),
            URLQueryItem(name: "include", value: "images"),
            URLQueryItem(name: "limit", value: "25"),
        ]

        var request = URLRequest(url: components.url!)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")

        let (data, response) = try await session.data(for: request)
        try Self.validate(response)

        let envelope = try JSONDecoder().decode(ViceCityListResponse<ViceCityOutfitDTO>.self, from: data)
        return envelope.data.map(ViceCityOutfitAdapter.toDomain)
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
