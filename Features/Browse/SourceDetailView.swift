import SwiftUI

struct SourceDetailView: View {
    let source: Source
    @StateObject private var networkManager = NetworkManager.shared
    @State private var mangas: [Manga] = []
    @State private var loading = true
    @State private var searchText = ""
    @State private var errorMessage: String?
    @AppStorage("libraryColumns") private var columnCount: Int = 2
    
    var columns: [GridItem] {
        let minWidth: CGFloat = columnCount >= 4 ? 60 : (columnCount == 3 ? 90 : 120)
        return Array(repeating: GridItem(.flexible(minimum: minWidth, maximum: 180), spacing: 24, alignment: .top), count: columnCount)
    }
    
    var body: some View {
        ScrollView {
            if loading {
                ProgressView()
                    .padding(.top, 50)
            } else if let error = errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.red)
                    Text("Failed to load")
                        .font(.headline)
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        Task {
                            await loadMangas()
                        }
                    }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
                }
                .padding()
            } else if mangas.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "book.closed")
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                    Text("No manga found")
                        .foregroundColor(.gray)
                }
                .padding(.top, 50)
            } else {
                LazyVGrid(columns: columns, spacing: 24) {
                    ForEach(mangas) { manga in
                        NavigationLink(destination: MangaDetailView(mangaId: manga.id)) {
                            MangaItemView(manga: manga)
                        }
                    }
                }
                .padding()
            }
        }
        .navigationTitle(source.name)
        .background(Color.black)
        .searchable(text: $searchText, prompt: "Search \(source.name)")
        .onSubmit(of: .search) {
            Task {
                await loadMangas()
            }
        }
        .task {
            await loadMangas()
        }
    }
    
    func loadMangas() async {
        loading = true
        errorMessage = nil
        Logger.shared.info("Loading mangas from source: \(source.name) (ID: \(source.id))")
        do {
            let page = try await networkManager.fetchSourceMangas(sourceId: source.id, query: searchText)
            mangas = page.mangas
            loading = false
            Logger.shared.info("Loaded \(mangas.count) mangas from source")
        } catch {
            Logger.shared.error("Error loading source mangas: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
            loading = false
        }
    }
}
