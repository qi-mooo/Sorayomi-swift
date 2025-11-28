import SwiftUI

struct SettingsView: View {
    @StateObject private var networkManager = NetworkManager.shared
    @AppStorage("libraryColumns") private var columnCount: Int = 2
    @AppStorage("nextChapterTriggerHeight") private var nextChapterTriggerHeight: Double = 80
    @AppStorage("preloadCount") private var preloadCount: Int = 4
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Server")) {
                    TextField("Server URL", text: $networkManager.serverUrl)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                }
                
                Section(header: Text("Appearance")) {
                    Toggle("Enable Liquid Glass", isOn: .constant(true))
                        .disabled(true)
                    
                    Picker("Library Grid Layout", selection: $columnCount) {
                        HStack {
                            Image(systemName: "square.grid.2x2")
                            Text("2 Columns")
                        }.tag(2)
                        HStack {
                            Image(systemName: "square.grid.3x3")
                            Text("3 Columns")
                        }.tag(3)
                        HStack {
                            Image(systemName: "square.grid.4x3")
                            Text("4 Columns")
                        }.tag(4)
                    }
                }
                
                Section(header: Text("Reader")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Next Chapter Trigger Distance")
                        HStack {
                            Text("Short")
                                .font(.caption)
                                .foregroundColor(.gray)
                            Slider(value: $nextChapterTriggerHeight, in: 50...100, step: 10)
                            Text("Long")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Text("\(Int(nextChapterTriggerHeight))pt")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Preload Images: \(preloadCount)")
                        Slider(value: Binding(
                            get: { Double(preloadCount) },
                            set: { preloadCount = Int($0) }
                        ), in: 1...50, step: 1)
                    }
                }
                
                Section(header: Text("Debug")) {
                    NavigationLink(destination: LogsView()) {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                            Text("View Logs")
                        }
                    }
                }
                
                Section(header: Text("Storage")) {
                    HStack {
                        Text("Cache Size")
                        Spacer()
                        Text(ImageCache.shared.cacheSize())
                            .foregroundColor(.gray)
                    }
                    
                    Picker("Max Cache Size", selection: Binding(
                        get: { ImageCache.shared.maxCacheSize },
                        set: { ImageCache.shared.maxCacheSize = $0 }
                    )) {
                        Text("100 MB").tag(Int64(100 * 1024 * 1024))
                        Text("500 MB").tag(Int64(500 * 1024 * 1024))
                        Text("1 GB").tag(Int64(1024 * 1024 * 1024))
                        Text("2 GB").tag(Int64(2 * 1024 * 1024 * 1024))
                    }
                    
                    Button(role: .destructive, action: {
                        ImageCache.shared.clearCache()
                    }) {
                        Text("Clear Image Cache")
                    }
                }
                
                Section(header: Text("About")) {
                    Text("Sorayomi-swift v0.1")
                    Text("Tachidesk Client")
                }
            }
            .navigationTitle("Settings")
            .scrollContentBackground(.hidden)
            .background(Color.black.opacity(0.9))
        }
    }
}
