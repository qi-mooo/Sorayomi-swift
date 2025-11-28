import SwiftUI

enum ReadingMode: String, CaseIterable, Identifiable {
    case leftToRight = "Left to Right"
    case rightToLeft = "Right to Left"
    case webtoon = "Webtoon (Vertical)"
    
    var id: String { self.rawValue }
    var icon: String {
        switch self {
        case .leftToRight: return "arrow.right.square"
        case .rightToLeft: return "arrow.left.square"
        case .webtoon: return "arrow.up.square"
        }
    }
}

struct ViewOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct PageVisibilityKey: PreferenceKey {
    typealias Value = [Int: CGRect]
    static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue()) { $1 }
    }
}

struct ReaderView: View {
    let initialChapterId: Int
    let mangaId: Int?
    
    @State private var currentChapterId: Int
    @State private var imageUrls: [String] = []
    @State private var loading = true
    @State private var currentPage = 0
    
    // State for pull-to-load logic
    @State private var pullProgress: Double = 0 // 0.0 to 1.0 (threshold)
    @State private var isPullingFurther = false
    @State private var contentBottomY: CGFloat = 100000 // Start hidden far below
    
    init(chapterId: Int, mangaId: Int? = nil) {
        self.initialChapterId = chapterId
        self.mangaId = mangaId
        _currentChapterId = State(initialValue: chapterId)
    }
    
    @State private var chapters: [Chapter] = []
    @State private var currentChapterIndex: Int?
    @State private var showChapterList = false
    @State private var nextChapterLoading = false
    
    @AppStorage("readingMode") private var readingMode: ReadingMode = .rightToLeft
    @AppStorage("nextChapterTriggerHeight") private var nextChapterTriggerHeight: Double = 150
    @AppStorage("preloadCount") private var preloadCount: Int = 4
    @State private var showControls = false
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var tabBarManager: TabBarManager
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if loading {
                ProgressView()
            } else {
                // Reader Content
                Group {
                    switch readingMode {
                    case .webtoon:
                        GeometryReader { viewportProxy in
                            ZStack(alignment: .top) {
                                ScrollView {
                                    ZStack(alignment: .top) {
                                        LazyVStack(spacing: 0) {
                                            ForEach(0..<imageUrls.count, id: \.self) { index in
                                                ReaderPage(url: imageUrls[index], index: index)
                                                    .background(GeometryReader { proxy in
                                                        Color.clear.preference(
                                                            key: PageVisibilityKey.self,
                                                            value: [index: proxy.frame(in: .named("viewport"))]
                                                        )
                                                    })
                                            }
                                        }
                                        
                                        // Anchor to track content bottom
                                        // Placed in ZStack with minHeight=viewport to handle short content
                                        Color.clear.frame(height: 1)
                                            .frame(maxHeight: .infinity, alignment: .bottom)
                                            .background(
                                                GeometryReader { proxy in
                                                    Color.clear.preference(
                                                        key: ViewOffsetKey.self,
                                                        value: proxy.frame(in: .named("viewport")).maxY
                                                    )
                                                }
                                            )
                                    }
                                    .frame(minHeight: viewportProxy.size.height)
                                }
                                .coordinateSpace(name: "webtoonScroll")
                                .ignoresSafeArea()
                                .onPreferenceChange(ViewOffsetKey.self) { maxY in
                                    contentBottomY = maxY
                                    
                                    let viewportHeight = viewportProxy.size.height
                                    // dragDistance > 0 means content is pulled up past viewport bottom
                                    let dragDistance = viewportHeight - maxY
                                    
                                    // Logic
                                    let triggerHeight = nextChapterTriggerHeight
                                    let extraThreshold: CGFloat = 80.0
                                    
                                    // Show "Continue pulling" when footer is fully revealed
                                    isPullingFurther = dragDistance > triggerHeight
                                    
                                    // Calculate progress for rotation
                                    if isPullingFurther {
                                        pullProgress = max(0, (dragDistance - triggerHeight) / extraThreshold)
                                    } else {
                                        pullProgress = 0
                                    }
                                    
                                    // Trigger
                                    if dragDistance > (triggerHeight + extraThreshold) && !nextChapterLoading {
                                        if let next = getNextChapter() {
                                            let generator = UIImpactFeedbackGenerator(style: .medium)
                                            generator.impactOccurred()
                                            loadNextChapter(next)
                                        }
                                    }
                                }
                                .onPreferenceChange(PageVisibilityKey.self) { frames in
                                    let viewportCenter = viewportProxy.size.height / 2
                                    if let closest = frames.min(by: { abs($0.value.midY - viewportCenter) < abs($1.value.midY - viewportCenter) }) {
                                        if currentPage != closest.key {
                                            currentPage = closest.key
                                            preloadImages(around: currentPage)
                                        }
                                    }
                                }
                                
                                // Footer Overlay
                                if let nextChapter = getNextChapter() {
                                    VStack(spacing: 0) {
                                        Divider()
                                            .background(Color.white.opacity(0.3))
                                        
                                        HStack(spacing: 16) {
                                            if isPullingFurther {
                                                Image(systemName: "arrow.down.circle.fill")
                                                    .font(.system(size: 32))
                                                    .rotationEffect(.degrees(180 * min(1.0, pullProgress)))
                                                
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text("Continue pulling...")
                                                        .font(.headline)
                                                    Text(nextChapter.name)
                                                        .font(.caption)
                                                        .foregroundColor(.gray)
                                                        .lineLimit(1)
                                                }
                                            } else {
                                                Image(systemName: "arrow.down.circle.fill")
                                                    .font(.system(size: 32))
                                                
                                                VStack(alignment: .leading, spacing: 4) {
                                                    Text("Pull to Next Chapter")
                                                        .font(.headline)
                                                    Text(nextChapter.name)
                                                        .font(.caption)
                                                        .foregroundColor(.gray)
                                                        .lineLimit(1)
                                                }
                                            }
                                            
                                            Spacer()
                                            
                                            if nextChapterLoading {
                                                ProgressView()
                                            }
                                        }
                                        .padding(.horizontal, 20)
                                        .frame(maxHeight: .infinity)
                                    }
                                    .frame(height: nextChapterTriggerHeight)
                                    .frame(maxWidth: .infinity)
                                    .foregroundColor(.white)
                                    .background(Color.black.opacity(0.9))
                                    .offset(y: contentBottomY)
                                }
                            }
                            .coordinateSpace(name: "viewport")
                        }
                    case .leftToRight:
                        TabView(selection: $currentPage) {
                            ForEach(0..<imageUrls.count, id: \.self) { index in
                                ReaderPage(url: imageUrls[index], index: index)
                                    .tag(index)
                                    .ignoresSafeArea()
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .ignoresSafeArea()
                        .onChange(of: currentPage) { newValue in
                            preloadImages(around: newValue)
                        }
                    case .rightToLeft:
                        TabView(selection: $currentPage) {
                            ForEach(0..<imageUrls.count, id: \.self) { index in
                                ReaderPage(url: imageUrls[index], index: index)
                                    .tag(index)
                                    .rotationEffect(.degrees(180)) // Rotate content back
                                    .ignoresSafeArea()
                            }
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .rotationEffect(.degrees(180)) // Rotate TabView to invert swipe direction
                        .ignoresSafeArea()
                        .onChange(of: currentPage) { newValue in
                            preloadImages(around: newValue)
                        }
                    }
                }
                .onTapGesture {
                    withAnimation {
                        showControls.toggle()
                    }
                }
                
                // Overlay controls
                if showControls {
                    VStack {
                        // Top Bar
                        HStack {
                            Button(action: {
                                dismiss()
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "chevron.left")
                                    Text("Back")
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial)
                                .cornerRadius(20)
                            }
                            
                            Spacer()
                            
                            // Chapter List Button
                            Button(action: {
                                showChapterList = true
                            }) {
                                Image(systemName: "list.bullet")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(.ultraThinMaterial)
                                    .cornerRadius(20)
                            }
                            
                            Menu {
                                Picker("Reading Mode", selection: $readingMode) {
                                    ForEach(ReadingMode.allCases) { mode in
                                        Label(mode.rawValue, systemImage: mode.icon)
                                            .tag(mode)
                                    }
                                }
                            } label: {
                                Image(systemName: "gearshape.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(.ultraThinMaterial)
                                    .cornerRadius(20)
                            }
                        }
                        .padding()
                        .background(
                            LinearGradient(
                                colors: [Color.black.opacity(0.5), Color.clear],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        
                        Spacer()
                        
                        // Bottom Bar
                        HStack {
                            Text("\(currentPage + 1) / \(imageUrls.count)")
                                .foregroundColor(.white)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial)
                                .cornerRadius(20)
                        }
                        .padding()
                        .padding(.bottom, 20)
                        .background(
                            LinearGradient(
                                colors: [Color.clear, Color.black.opacity(0.5)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    }
                    .transition(.opacity)
                }
            }
        }
        .navigationBarHidden(true)
        .persistentSystemOverlays(.hidden) // Hide home indicator
        .statusBar(hidden: !showControls)
        .task {
            await fetchPages()
            if let mangaId = mangaId {
                await fetchChapters(mangaId: mangaId)
            }
        }
        .onAppear {
            tabBarManager.isHidden = true
        }
        .onDisappear {
            tabBarManager.isHidden = false
            // Mark read on exit
            Task {
                await NetworkManager.shared.markChapterRead(chapterId: currentChapterId, read: true)
            }
        }
        .sheet(isPresented: $showChapterList) {
            ChapterListView(chapters: chapters, currentChapterId: currentChapterId) { selectedChapter in
                currentChapterId = selectedChapter.id
                showChapterList = false
                loading = true
                Task {
                    await fetchPages()
                    // Update index
                    if let index = chapters.firstIndex(where: { $0.id == selectedChapter.id }) {
                        currentChapterIndex = index
                    }
                }
            }
        }
    }
    
    func fetchPages() async {
        do {
            let pages = try await NetworkManager.shared.fetchChapterPages(chapterId: currentChapterId)
            // Map relative paths to full URLs
            imageUrls = pages.compactMap { NetworkManager.shared.fullUrl(from: $0)?.absoluteString }
            loading = false
            // Initial preload
            preloadImages(around: 0)
        } catch {
            print("Error fetching pages: \(error)")
            loading = false
        }
    }
    
    func fetchChapters(mangaId: Int) async {
        do {
            // Reuse fetchMangaDetails to get chapters
            if let details = try await NetworkManager.shared.fetchMangaDetails(id: mangaId) {
                self.chapters = details.chapters.nodes
                self.currentChapterIndex = chapters.firstIndex(where: { $0.id == currentChapterId })
            }
        } catch {
            print("Error fetching chapters: \(error)")
        }
    }
    
    func getNextChapter() -> Chapter? {
        guard let index = currentChapterIndex else { return nil }
        // Try to find the next chapter based on chapter number first
        let currentNumber = chapters[index].chapterNumber
        
        // Check if we can find a chapter with a higher number (next chapter)
        // This handles both ascending and descending lists
        if let next = chapters.first(where: { $0.chapterNumber > currentNumber && $0.chapterNumber < currentNumber + 2 }) {
             return next
        }
        
        // Fallback to index based navigation if numbering is weird
        // If user said it was reversed with index - 1, let's try index + 1 (assuming ascending order)
        // Or if descending [10, 9, 8], current 9 (idx 1), next 10 (idx 0). 
        // If user got 8, it means list was [10, 9, 8] and I picked 8. Wait.
        // If list is [10, 9, 8], current 9. index-1 is 10. index+1 is 8.
        // User said "became previous chapter". If they were at 9 and got 8, then I did index+1.
        // But I did index-1. So index-1 gave them "previous".
        // This implies list is ASCENDING [8, 9, 10]. Current 9 (idx 1). index-1 is 8 (previous).
        // So I need index + 1 to get 10.
        
        if index + 1 < chapters.count {
            return chapters[index + 1]
        }
        return nil
    }
    
    func loadNextChapter(_ chapter: Chapter) {
        guard !nextChapterLoading else { return }
        nextChapterLoading = true
        
        Logger.shared.info("Loading next chapter: \(chapter.name)")
        
        let previousChapterId = currentChapterId // Save the previous chapter ID
        
        Task {
            // Switch to next chapter
            await MainActor.run {
                currentChapterId = chapter.id
                if let index = chapters.firstIndex(where: { $0.id == chapter.id }) {
                    currentChapterIndex = index
                }
                loading = true
                currentPage = 0
            }
            
            // Fetch new chapter pages
            await fetchPages()
            
            // Now mark the PREVIOUS chapter as read (after successfully loading the new chapter)
            await NetworkManager.shared.markChapterRead(chapterId: previousChapterId, read: true)
            
            await MainActor.run {
                nextChapterLoading = false
                Logger.shared.info("Successfully loaded next chapter")
            }
        }
    }
    
    func preloadImages(around index: Int) {
        let start: Int
        let end: Int
        
        if readingMode == .webtoon {
             // Webtoon: Preload forward from current page
             start = index // Strictly start from current
             end = min(imageUrls.count - 1, index + preloadCount)
        } else {
             // Paged: Preload around center
             let half = max(1, preloadCount / 2)
             start = max(0, index - half)
             end = min(imageUrls.count - 1, index + half + (preloadCount % 2))
        }
        
        let urlsToPreload = imageUrls[start...end].compactMap { URL(string: $0) }
        ImageCache.shared.preload(urls: urlsToPreload)
    }
}

struct ChapterListView: View {
    let chapters: [Chapter]
    let currentChapterId: Int
    let onSelect: (Chapter) -> Void
    
    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                List(chapters) { chapter in
                    Button(action: { onSelect(chapter) }) {
                        HStack {
                            Text(chapter.name)
                                .foregroundColor(chapter.id == currentChapterId ? .blue : .primary)
                            Spacer()
                            if chapter.isRead {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    .id(chapter.id)
                }
                .onAppear {
                    proxy.scrollTo(currentChapterId, anchor: .center)
                }
            }
            .navigationTitle("Chapters")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct ReaderPage: View {
    let url: String
    let index: Int
    @State private var reloadTrigger = UUID()
    @State private var retryCount = 0
    @State private var image: UIImage?
    @State private var error: Error?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else if error != nil {
                VStack(spacing: 16) {
                    if retryCount < 3 {
                        ProgressView()
                            .onAppear {
                                dispatchRetry()
                            }
                    } else {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.red)
                        Text("Failed to load page \(index + 1)")
                            .foregroundColor(.gray)
                        Button(action: {
                            retryCount = 0
                            error = nil
                            loadImage()
                        }) {
                            HStack {
                                Image(systemName: "arrow.clockwise")
                                Text("Retry")
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        loadImage()
                    }
            }
        }
        .id(reloadTrigger)
    }
    
    func loadImage() {
        guard let imageUrl = URL(string: url) else { return }
        
        Task {
            do {
                image = try await ImageCache.shared.getImage(for: imageUrl)
            } catch {
                self.error = error
            }
        }
    }
    
    func dispatchRetry() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            retryCount += 1
            error = nil
            loadImage()
        }
    }
}

