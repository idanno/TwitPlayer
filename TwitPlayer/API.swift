import Foundation

actor TwitAPI {
    static let shared = TwitAPI()
    /// The API stamps every resource with `ttl: 600`.
    static let cacheLifetime: TimeInterval = 600
    static let episodePageSize = 25
    private let cacheLimit = 20
    private var cache: [URL: (Date, Any)] = [:]
    private let decoder = JSONDecoder()
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        return URLSession(configuration: config)
    }()

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        var parts = URLComponents(string: "https://api.twit.tv/api/v1.0/\(path)")!
        parts.queryItems = query
        let url = parts.url!
        if let (date, value) = cache[url], Date().timeIntervalSince(date) < Self.cacheLifetime, let cached = value as? T {
            return cached
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else { throw APIError(status: http.statusCode) }
        let result = try decoder.decode(T.self, from: data)
        cache[url] = (Date(), result)
        if cache.count > cacheLimit, let oldest = cache.min(by: { $0.value.0 < $1.value.0 })?.key { cache[oldest] = nil }
        return result
    }
    func shows() async throws -> [Show] {
        var result: [Show] = []
        var page = 1
        while true {
            let response: ShowsResponse = try await get("shows", query: [
                .init(name: "page", value: String(page)), .init(name: "range", value: "100"),
                .init(name: "sort", value: "label")])
            result += response.shows
            if response.shows.isEmpty || result.count >= response.count { break }
            page += 1
        }
        return result
    }
    func episodes(showID: String? = nil, page: Int = 1) async throws -> EpisodesResponse {
        var query: [URLQueryItem] = [.init(name: "page", value: String(page)),
            .init(name: "range", value: String(Self.episodePageSize)), .init(name: "sort", value: "-airingDate")]
        if let showID { query.append(.init(name: "filter[shows]", value: showID)) }
        return try await get("episodes", query: query)
    }
}

/// A non-2xx reply from the TWiT API, as distinct from a request that failed to reach it.
struct APIError: Error {
    let status: Int
}

extension Error {
    /// How to finish a "couldn't load" message, by whether the request ever reached the network.
    var loadFailureHint: String {
        if let urlError = self as? URLError,
           [.notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .timedOut]
               .contains(urlError.code) {
            return "Check your connection and try again."
        }
        return "TWiT’s service may be unavailable. Please try again later."
    }
}
