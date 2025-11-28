import Foundation
import SwiftUI

struct GraphQLPayload<T: Encodable>: Encodable {
    let query: String
    let variables: T?
}

struct GraphQLResponse<T: Decodable>: Decodable {
    let data: T?
    let errors: [GraphQLError]?
}

struct GraphQLError: Decodable {
    let message: String
}

class NetworkManager: ObservableObject {
    static let shared = NetworkManager()
    
    @AppStorage("serverUrl") var serverUrl: String = "http://127.0.0.1:4567"
    
    private var apiUrl: URL? {
        // Ensure serverUrl doesn't have trailing slash
        let trimmedUrl = serverUrl.trimmingCharacters(in: .init(charactersIn: "/"))
        return URL(string: trimmedUrl)?.appendingPathComponent("api/graphql")
    }
    
    func fullUrl(from path: String) -> URL? {
        let trimmedUrl = serverUrl.trimmingCharacters(in: .init(charactersIn: "/"))
        // If path already starts with http, return it
        if path.hasPrefix("http") {
            return URL(string: path)
        }
        // Ensure path has leading slash if needed
        let cleanPath = path.hasPrefix("/") ? path : "/" + path
        return URL(string: trimmedUrl + cleanPath)
    }
    
    func fetchMangas() async throws -> [Manga] {
        guard let url = apiUrl else {
            Logger.shared.error("Invalid API URL")
            throw URLError(.badURL)
        }
        
        Logger.shared.info("Fetching library mangas from: \(url.absoluteString)")
        
        // Simplified query for library mangas
        // BooleanFilterInput uses distinctFrom, so we use distinctFrom: false to get true values
        let query = """
        query GetLibraryMangas {
          mangas(
            filter: { inLibrary: { distinctFrom: false } }
            first: 100
          ) {
            nodes {
              id
              title
              thumbnailUrl
              author
              artist
              description
              genre
              status
              inLibrary
            }
          }
        }
        """
        
        // Variables is explicit optional string type to satisfy generic
        let payload = GraphQLPayload(query: query, variables: nil as String?)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60 // Increase timeout to 60 seconds
        request.httpBody = try JSONEncoder().encode(payload)
        
        Logger.shared.debug("Sending GraphQL request: GetLibraryMangas")
        
        let (data, httpResponse) = try await URLSession.shared.data(for: request)
        
        if let response = httpResponse as? HTTPURLResponse {
            Logger.shared.info("HTTP Response: \(response.statusCode)")
        }
        
        let response = try JSONDecoder().decode(GraphQLResponse<MangaResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
            Logger.shared.error("GraphQL Errors: \(errors.map { $0.message }.joined(separator: ", "))")
            throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
        
        let mangas = response.data?.mangas.nodes ?? []
        Logger.shared.info("Successfully fetched \(mangas.count) mangas from library")
        
        return mangas
    }
    
    func fetchMangaDetails(id: Int) async throws -> MangaDetails? {
         guard let url = apiUrl else {
             Logger.shared.error("fetchMangaDetails: Invalid API URL")
             return nil
         }
         
         Logger.shared.info("Fetching manga details for ID: \(id)")
         
         let query = """
         query GetManga($id: Int!) {
           manga(id: $id) {
             id
             title
             thumbnailUrl
             description
             author
             artist
             genre
             status
             inLibrary
           }
         }
         """
        
        struct Variables: Encodable {
            let id: Int
        }
        
        let payload = GraphQLPayload(query: query, variables: Variables(id: id))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        Logger.shared.debug("Sending GraphQL request: GetManga")
        
        let (data, httpResponse) = try await URLSession.shared.data(for: request)
        
        if let response = httpResponse as? HTTPURLResponse {
            Logger.shared.info("HTTP Response: \(response.statusCode)")
        }
        
        let response = try JSONDecoder().decode(GraphQLResponse<MangaDetailsResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
            Logger.shared.error("GraphQL Errors: \(errors.map { $0.message }.joined(separator: ", "))")
            throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
        
        guard let manga = response.data?.manga else {
            Logger.shared.warning("No manga data returned for ID: \(id)")
            return nil
        }
        
        Logger.shared.info("Successfully fetched manga details for: \(manga.title)")
        
        // Now fetch chapters separately
        let chapters = try await fetchChapters(mangaId: id)
        
        // Combine manga info with chapters
        return MangaDetails(
            id: manga.id,
            title: manga.title,
            thumbnailUrl: manga.thumbnailUrl,
            description: manga.description,
            author: manga.author,
            artist: manga.artist,
            genre: manga.genre,
            status: manga.status,
            inLibrary: manga.inLibrary,
            chapters: ChapterConnection(nodes: chapters)
        )
    }
    
    private func fetchChapters(mangaId: Int) async throws -> [Chapter] {
        guard let url = apiUrl else {
            Logger.shared.error("fetchChapters: Invalid API URL")
            return []
        }
        
        Logger.shared.info("Fetching chapters for manga ID: \(mangaId)")
        
        let query = """
        mutation GetChaptersByMangaId($input: FetchChaptersInput!) {
          fetchChapters(input: $input) {
            chapters {
              id
              name
              chapterNumber
              uploadDate
              isRead
              url
            }
          }
        }
        """
        
        struct Variables: Encodable {
            let input: FetchInput
        }
        
        struct FetchInput: Encodable {
            let mangaId: Int
        }
        
        let variables = Variables(input: FetchInput(mangaId: mangaId))
        let payload = GraphQLPayload(query: query, variables: variables)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        Logger.shared.debug("Sending GraphQL mutation: GetChaptersByMangaId")
        
        let (data, _) = try await URLSession.shared.data(for: request)
        
        // Decode response
        // We need a different response structure for fetchChapters mutation
        let response = try JSONDecoder().decode(GraphQLResponse<FetchChaptersResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
            Logger.shared.error("GraphQL Errors: \(errors.map { $0.message }.joined(separator: ", "))")
            throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
        
        let chapters = response.data?.fetchChapters.chapters ?? []
        Logger.shared.info("Successfully fetched \(chapters.count) chapters")
        
        return chapters
    }
    
    func fetchChapterPages(chapterId: Int) async throws -> [String] {
        guard let url = apiUrl else { return [] }
        
        let query = """
        mutation GetChapterPages($input: FetchChapterPagesInput!) {
          fetchChapterPages(input: $input) {
            pages
          }
        }
        """
        
        struct Variables: Encodable {
            let input: FetchInput
        }
        
        struct FetchInput: Encodable {
            let chapterId: Int
        }
        
        let payload = GraphQLPayload(query: query, variables: Variables(input: FetchInput(chapterId: chapterId)))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GraphQLResponse<ChapterPagesResponseData>.self, from: data)
        
        return response.data?.fetchChapterPages.pages ?? []
    }
    
    func fetchSources() async throws -> [Source] {
        guard let url = apiUrl else { 
            Logger.shared.error("fetchSources: Invalid API URL")
            return [] 
        }
        
        Logger.shared.info("Fetching sources from: \(url.absoluteString)")
        
        let query = """
        query SourceList {
          sources {
            nodes {
              id
              name
              iconUrl
              supportsLatest
              isNsfw
            }
          }
        }
        """
        
        let payload = GraphQLPayload(query: query, variables: nil as String?)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GraphQLResponse<SourceListResponseData>.self, from: data)
        
        return response.data?.sources.nodes ?? []
    }
    
    func fetchExtensions() async throws -> [Extension] {
        guard let url = apiUrl else { return [] }
        
        // fetchExtensions is a mutation in Tachidesk
        let query = """
        mutation FetchExtensionList {
          fetchExtensions(input: {}) {
            extensions {
              pkgName
              name
              iconUrl
              isInstalled
              hasUpdate
              lang
              versionName
            }
          }
        }
        """
        
        let payload = GraphQLPayload(query: query, variables: nil as String?)
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GraphQLResponse<ExtensionListResponseData>.self, from: data)
        
        return response.data?.fetchExtensions.extensions ?? []
    }
    
    func fetchSourceMangas(sourceId: String, page: Int = 1, query: String = "") async throws -> SourceMangaPage {
        guard let url = apiUrl else {
            Logger.shared.error("fetchSourceMangas: Invalid API URL")
            return SourceMangaPage(hasNextPage: false, mangas: [])
        }
        
        Logger.shared.info("Fetching mangas from source: \(sourceId), page: \(page), query: '\(query)'")
        
        let graphqlQuery = """
        mutation FetchSourceManga($input: FetchSourceMangaInput!) {
          fetchSourceManga(input: $input) {
            hasNextPage
            mangas {
              id
              title
              thumbnailUrl
              author
              artist
              description
              genre
              status
              inLibrary
            }
          }
        }
        """
        
        struct Variables: Encodable {
            let input: FetchInput
        }
        
        struct FetchInput: Encodable {
            let source: String
            let page: Int
            let query: String
            let type: FetchType
        }
        
        enum FetchType: String, Encodable {
            case SEARCH
            case POPULAR
            case LATEST
        }
        
        let type: FetchType = query.isEmpty ? .POPULAR : .SEARCH
        let variables = Variables(input: FetchInput(source: sourceId, page: page, query: query, type: type))
        let payload = GraphQLPayload(query: graphqlQuery, variables: variables)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(payload)
        
        Logger.shared.debug("Sending GraphQL request: FetchSourceManga")
        
        let (data, httpResponse) = try await URLSession.shared.data(for: request)
        
        if let response = httpResponse as? HTTPURLResponse {
            Logger.shared.info("HTTP Response: \(response.statusCode)")
        }
        
        let response = try JSONDecoder().decode(GraphQLResponse<SourceMangaResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
            Logger.shared.error("GraphQL Errors: \(errors.map { $0.message }.joined(separator: ", "))")
            throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
        
        let result = response.data?.fetchSourceManga ?? SourceMangaPage(hasNextPage: false, mangas: [])
        Logger.shared.info("Successfully fetched \(result.mangas.count) mangas from source")
        
        return result
    }
    
    func toggleLibrary(mangaId: Int, inLibrary: Bool) async throws -> Bool {
        guard let url = apiUrl else { return false }
        
        Logger.shared.info("Toggling library status for manga \(mangaId) to: \(inLibrary)")
        
        let query = """
        mutation UpdateManga($input: UpdateMangaInput!) {
          updateManga(input: $input) {
            manga {
              id
              inLibrary
            }
          }
        }
        """
        
        struct Variables: Encodable {
            let input: UpdateInput
        }
        
        struct UpdateInput: Encodable {
            let id: Int
            let patch: PatchInput
        }
        
        struct PatchInput: Encodable {
            let inLibrary: Bool
        }
        
        let variables = Variables(input: UpdateInput(id: mangaId, patch: PatchInput(inLibrary: inLibrary)))
        let payload = GraphQLPayload(query: query, variables: variables)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GraphQLResponse<UpdateMangaResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
            Logger.shared.error("GraphQL Errors: \(errors.map { $0.message }.joined(separator: ", "))")
            throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
        
        let result = response.data?.updateManga.manga.inLibrary ?? false
        Logger.shared.info("Successfully toggled library status to: \(result)")
        return result
    }
    
    func installExtension(pkgName: String) async throws {
        try await updateExtension(pkgName: pkgName, install: true)
    }
    
    func uninstallExtension(pkgName: String) async throws {
        try await updateExtension(pkgName: pkgName, uninstall: true)
    }
    
    func markChapterRead(chapterId: Int, read: Bool) async {
        guard let url = apiUrl else { return }
        
        Logger.shared.info("Marking chapter \(chapterId) as read: \(read)")
        
        let query = """
        mutation UpdateChapter($input: UpdateChapterInput!) {
          updateChapter(input: $input) {
            chapter {
              id
              isRead
            }
          }
        }
        """
        
        struct Variables: Encodable {
            let input: UpdateInput
        }
        
        struct UpdateInput: Encodable {
            let id: Int
            let patch: PatchInput
        }
        
        struct PatchInput: Encodable {
            let isRead: Bool
        }
        
        let payload = GraphQLPayload(query: query, variables: Variables(input: UpdateInput(id: chapterId, patch: PatchInput(isRead: read))))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        do {
            request.httpBody = try JSONEncoder().encode(payload)
        } catch {
            Logger.shared.error("Error encoding payload: \(error)")
            return
        }
        
        // Fire and forget
        do {
            let _ = try await URLSession.shared.data(for: request)
            Logger.shared.info("Successfully marked chapter \(chapterId) as read")
        } catch {
            Logger.shared.error("Error marking chapter read: \(error)")
        }
    }
    
    private func updateExtension(pkgName: String, install: Bool = false, uninstall: Bool = false) async throws {
        guard let url = apiUrl else { return }
        
        let query = """
        mutation UpdateExtension($id: String!, $install: Boolean = false, $uninstall: Boolean = false) {
          updateExtension(
            input: {id: $id, patch: {install: $install, uninstall: $uninstall}}
          ) {
            clientMutationId
          }
        }
        """
        
        struct Variables: Encodable {
            let id: String
            let install: Bool
            let uninstall: Bool
        }
        
        let payload = GraphQLPayload(query: query, variables: Variables(id: pkgName, install: install, uninstall: uninstall))
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(payload)
        
        let (data, _) = try await URLSession.shared.data(for: request)
        let response = try JSONDecoder().decode(GraphQLResponse<ExtensionUpdateResponseData>.self, from: data)
        
        if let errors = response.errors, !errors.isEmpty {
             throw NSError(domain: "GraphQL", code: 0, userInfo: [NSLocalizedDescriptionKey: errors.first?.message ?? "Unknown error"])
        }
    }
}

// MARK: - Response Structures

struct MangaResponseData: Decodable {
    let mangas: MangaConnection
}

struct MangaConnection: Decodable {
    let nodes: [Manga]
}

struct MangaDetailsResponseData: Decodable {
    let manga: Manga
}

struct ChapterPageResponseData: Decodable {
    let chapters: ChapterConnection
}

struct ChapterPagesResponseData: Decodable {
    let fetchChapterPages: PagesData
}

struct PagesData: Decodable {
    let pages: [String]
}

struct SourceListResponseData: Decodable {
    let sources: SourceConnection
}

struct SourceConnection: Decodable {
    let nodes: [Source]
}

struct ExtensionListResponseData: Decodable {
    let fetchExtensions: ExtensionConnection
}

struct ExtensionConnection: Decodable {
    let extensions: [Extension]
}

struct FetchChaptersResponseData: Decodable {
    let fetchChapters: FetchChaptersPayload
}

struct FetchChaptersPayload: Decodable {
    let chapters: [Chapter]
}

struct SourceMangaResponseData: Decodable {
    let fetchSourceManga: SourceMangaPage
}

struct UpdateMangaResponseData: Decodable {
    let updateManga: UpdateMangaPayload
}

struct UpdateMangaPayload: Decodable {
    let manga: Manga
}

struct ExtensionUpdateResponseData: Decodable {
    // We don't strictly need the inner data if we just want to check for errors
}
