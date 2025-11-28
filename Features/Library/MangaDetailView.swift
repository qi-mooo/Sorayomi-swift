import SwiftUI

struct MangaDetailView: View {
    let mangaId: Int
    @StateObject private var networkManager = NetworkManager.shared
    @State private var details: MangaDetails?
    @State private var loading = true
    
    var body: some View {
        ScrollView {
            if loading {
                ProgressView()
                    .padding(.top, 100)
            } else if let details = details {
                VStack(alignment: .leading, spacing: 16) {
                    // Header Section
                    HStack(alignment: .top, spacing: 16) {
                        AsyncImage(url: networkManager.fullUrl(from: details.thumbnailUrl ?? "")) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            case .empty:
                                ProgressView()
                            default:
                                Color.gray
                            }
                        }
                        .frame(width: 120, height: 180)
                        .cornerRadius(12)
                        .liquidGlass()
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text(details.title)
                                .font(.title2)
                                .bold()
                                .foregroundColor(.white)
                            
                            Text(details.author ?? "Unknown Author")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Text(details.status ?? "Unknown Status")
                                .font(.caption)
                                .padding(6)
                                .background(Color.blue.opacity(0.3))
                                .cornerRadius(8)
                        }
                    }
                    .padding()
                    
                    // Action Buttons
                    HStack(spacing: 12) {
                        // Continue Reading Button
                        if let firstUnreadChapter = details.chapters.nodes.first(where: { !$0.isRead }) ?? details.chapters.nodes.first {
                            NavigationLink(destination: ReaderView(chapterId: firstUnreadChapter.id, mangaId: mangaId)) {
                                VStack(spacing: 4) {
                                    Image(systemName: "book.fill")
                                        .font(.system(size: 20))
                                    Text(details.chapters.nodes.first(where: { !$0.isRead }) != nil ? "Continue Reading" : "Start Reading")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .frame(maxWidth: .infinity, maxHeight: 60) // Fixed height
                                .padding(.vertical, 8)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                                .liquidGlass(cornerRadius: 12)
                            }
                        }
                        
                        // Add to Library Button
                        Button(action: {
                            toggleLibrary()
                        }) {
                            VStack(spacing: 4) {
                                Image(systemName: (details.inLibrary ?? false) ? "heart.fill" : "heart")
                                    .font(.system(size: 20))
                                Text((details.inLibrary ?? false) ? "In Library" : "Add to Library")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                            .frame(maxWidth: .infinity, maxHeight: 60) // Fixed height
                            .padding(.vertical, 8)
                            .background((details.inLibrary ?? false) ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                            .foregroundColor((details.inLibrary ?? false) ? .red : .blue)
                            .cornerRadius(12)
                            .liquidGlass(cornerRadius: 12)
                        }
                    }
                    .padding(.horizontal)
                    
                    // Description
                    if let description = details.description {
                        Text("Description")
                            .font(.headline)
                            .padding(.horizontal)
                        
                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                            .lineLimit(4)
                    }
                    
                    // Chapters
                    Text("Chapters")
                        .font(.headline)
                        .padding(.horizontal)
                        .padding(.top)
                    
                    LazyVStack {
                        ForEach(details.chapters.nodes) { chapter in
                            NavigationLink(destination: ReaderView(chapterId: chapter.id, mangaId: mangaId)) {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(chapter.name)
                                            .foregroundColor(.white)
                                        Text("Chapter \(String(format: "%.1f", chapter.chapterNumber))")
                                            .font(.caption)
                                            .foregroundColor(.gray)
                                    }
                                    Spacer()
                                    if chapter.read {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                    }
                                }
                                .padding()
                                .background(Color.white.opacity(0.05))
                                .cornerRadius(10)
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.bottom, 20)
            } else {
                Text("Failed to load details")
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .background(Color.black.ignoresSafeArea())
        .task {
            do {
                details = try await networkManager.fetchMangaDetails(id: mangaId)
                loading = false
            } catch {
                print("Error: \(error)")
                loading = false
            }
        }
    }
    
    func toggleLibrary() {
        guard let currentDetails = details else { return }
        Task {
            do {
                let newValue = try await networkManager.toggleLibrary(mangaId: currentDetails.id, inLibrary: !(currentDetails.inLibrary ?? false))
                // Update local state manually since we don't re-fetch
                details = MangaDetails(
                    id: currentDetails.id,
                    title: currentDetails.title,
                    thumbnailUrl: currentDetails.thumbnailUrl,
                    description: currentDetails.description,
                    author: currentDetails.author,
                    artist: currentDetails.artist,
                    genre: currentDetails.genre,
                    status: currentDetails.status,
                    inLibrary: newValue,
                    chapters: currentDetails.chapters
                )
            } catch {
                print("Error toggling library: \(error)")
            }
        }
    }
}
