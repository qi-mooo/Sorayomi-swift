import SwiftUI

struct MangaItemView: View {
    let manga: Manga
    
    var body: some View {
        VStack(spacing: 8) {
            // Cover Image Container with strict 2:3 aspect ratio
            Color.clear
                .aspectRatio(2/3, contentMode: .fit)
                .overlay(
                    AsyncImage(url: NetworkManager.shared.fullUrl(from: manga.coverUrl)) { phase in
                        switch phase {
                        case .empty:
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .overlay(ProgressView())
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure:
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                                .overlay(
                                    Image(systemName: "exclamationmark.triangle")
                                        .foregroundColor(.gray)
                                )
                        @unknown default:
                            Rectangle()
                                .fill(Color.gray.opacity(0.2))
                        }
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(color: Color.black.opacity(0.3), radius: 5, x: 0, y: 2)
            
            Text(manga.title)
                .font(.caption)
                .bold()
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .foregroundColor(.white)
                .frame(minWidth: 0, maxWidth: .infinity)
                .frame(height: 35, alignment: .top)
        }
        .padding(8)
        .frame(minWidth: 0, maxWidth: .infinity)
        .liquidGlass(cornerRadius: 12)
    }
}
