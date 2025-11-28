import Foundation

struct Manga: Identifiable, Decodable {
    let id: Int
    let title: String
    let thumbnailUrl: String?
    let author: String?
    let artist: String?
    let description: String?
    let genre: [String]?
    let status: String?
    let inLibrary: Bool?
    
    // Computed property for cover URL to handle relative paths if necessary
    var coverUrl: String {
        return thumbnailUrl ?? ""
    }
}

struct MangaDetails: Identifiable, Decodable {
    let id: Int
    let title: String
    let thumbnailUrl: String?
    let description: String?
    let author: String?
    let artist: String?
    let genre: [String]?
    let status: String?
    let inLibrary: Bool?
    let chapters: ChapterConnection
}

struct ChapterConnection: Decodable {
    let nodes: [Chapter]
}

struct Chapter: Identifiable, Decodable {
    let id: Int
    let name: String
    let url: String
    let uploadDate: String?
    let chapterNumber: Float
    let isRead: Bool
    
    // Computed property for backward compatibility
    var read: Bool { isRead }
}
