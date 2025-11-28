import SwiftUI

struct LibraryView: View {
    @StateObject private var networkManager = NetworkManager.shared
    @State private var mangas: [Manga] = []
    @AppStorage("libraryColumns") private var columnCount: Int = 2
    
    var columns: [GridItem] {
        let minWidth: CGFloat = columnCount >= 4 ? 60 : (columnCount == 3 ? 90 : 120)
        return Array(repeating: GridItem(.flexible(minimum: minWidth, maximum: 180), spacing: 24, alignment: .top), count: columnCount)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 24) {
                    ForEach(mangas) { manga in
                        NavigationLink(destination: MangaDetailView(mangaId: manga.id)) {
                            MangaItemView(manga: manga)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Picker("Grid Layout", selection: $columnCount) {
                            Text("2 Columns").tag(2)
                            Text("3 Columns").tag(3)
                            Text("4 Columns").tag(4)
                        }
                    } label: {
                        Image(systemName: "square.grid.2x2")
                            .font(.title3)
                    }
                }
            }
            .background(
                // Liquid Glass Background
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.3))
                        .frame(width: 300, height: 300)
                        .blur(radius: 50)
                        .offset(x: -100, y: -200)
                    
                    Circle()
                        .fill(Color.purple.opacity(0.3))
                        .frame(width: 300, height: 300)
                        .blur(radius: 50)
                        .offset(x: 100, y: 100)
                }
                .background(Color.black)
            )
            .task {
                do {
                    Logger.shared.info("LibraryView: Starting to fetch mangas")
                    mangas = try await networkManager.fetchMangas()
                    Logger.shared.info("LibraryView: Successfully loaded \(mangas.count) mangas")
                } catch {
                    Logger.shared.error("LibraryView: Error fetching mangas - \(error.localizedDescription)")
                    print("Error fetching mangas: \(error)")
                }
            }
        }
    }
}

