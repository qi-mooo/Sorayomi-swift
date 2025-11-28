import Foundation

struct Source: Identifiable, Decodable {
    let id: String
    let name: String
    let iconUrl: String?
    let supportsLatest: Bool
    let isNsfw: Bool
}

struct Extension: Identifiable, Decodable {
    let pkgName: String
    let name: String
    let iconUrl: String?
    let isInstalled: Bool
    let hasUpdate: Bool
    let lang: String?
    let versionName: String?
    
    var id: String { pkgName }
}

struct SourceMangaPage: Decodable {
    let hasNextPage: Bool
    let mangas: [Manga]
}
