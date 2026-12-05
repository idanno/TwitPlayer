import Foundation

actor TwitAPI {
    static let shared = TwitAPI()
    private var cache: [URL: (Date, Data)] = [:]
    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 25
        config.urlCache = URLCache(memoryCapacity: 16_000_000, diskCapacity: 64_000_000)
        return URLSession(configuration: config)
    }()

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        var parts = URLComponents(string: "https://api.twit.tv/api/v1.0/\(path)")!
        parts.queryItems = query
        let url = parts.url!
        if let (date, data) = cache[url], Date().timeIntervalSince(date) < 600 {
            return try JSONDecoder().decode(T.self, from: data)
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let result = try JSONDecoder().decode(T.self, from: data)
        cache[url] = (Date(), data)
        return result
    }
    func shows() async throws -> [Show] {
        var result: [Show] = []
        var page = 1
        while true {
            let response: ShowsResponse = try await get("shows", query: [
                .init(name: "page", value: String(page)), .init(name: "range", value: "25"),
                .init(name: "sort", value: "label")])
            result += response.shows
            if response.shows.isEmpty || result.count >= response.count { break }
            page += 1
        }
        return result
    }
    func episodes(showID: String? = nil, page: Int = 1) async throws -> EpisodesResponse {
        var query: [URLQueryItem] = [.init(name: "page", value: String(page)),
            .init(name: "range", value: "25"), .init(name: "sort", value: "-airingDate")]
        if let showID { query.append(.init(name: "filter[shows]", value: showID)) }
        return try await get("episodes", query: query)
    }
}
