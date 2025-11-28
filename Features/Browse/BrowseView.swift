import SwiftUI

struct BrowseView: View {
    @State private var selectedTab = 0
    @State private var searchText = ""
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Tab", selection: $selectedTab) {
                    Text("Sources").tag(0)
                    Text("Extensions").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()
                .background(.ultraThinMaterial)
                
                if selectedTab == 0 {
                    SourceListView(searchText: searchText)
                } else {
                    ExtensionListView(searchText: searchText)
                }
            }
            .navigationTitle("Browse")
            .background(Color.black)
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .automatic))
        }
    }
}

struct SourceListView: View {
    let searchText: String
    @State private var sources: [Source] = []
    @State private var loading = true
    
    var filteredSources: [Source] {
        if searchText.isEmpty { return sources }
        return sources.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }
    
    var body: some View {
        ScrollView {
            if loading {
                ProgressView()
                    .padding(.top, 50)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredSources) { source in
                        NavigationLink(destination: SourceDetailView(source: source)) {
                            HStack {
                                AsyncImage(url: NetworkManager.shared.fullUrl(from: source.iconUrl ?? "")) { image in
                                    image.resizable()
                                } placeholder: {
                                    Color.gray.opacity(0.3)
                                }
                                .frame(width: 40, height: 40)
                                .cornerRadius(8)
                                
                                Text(source.name)
                                    .foregroundColor(.white)
                                    .font(.headline)
                                
                                Spacer()
                                
                                if source.supportsLatest {
                                    Text("LATEST")
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.blue)
                                        .foregroundColor(.white)
                                        .cornerRadius(4)
                                }
                                
                                Image(systemName: "chevron.right")
                                    .foregroundColor(.gray)
                            }
                            .padding()
                            .background(Color.white.opacity(0.05))
                            .cornerRadius(12)
                            .liquidGlass(cornerRadius: 12)
                        }
                    }
                }
                .padding()
            }
        }
        .task {
            do {
                sources = try await NetworkManager.shared.fetchSources()
                loading = false
            } catch {
                print("Error loading sources: \(error)")
                loading = false
            }
        }
    }
}

struct ExtensionListView: View {
    let searchText: String
    @State private var extensions: [Extension] = []
    @State private var loading = true
    
    var filteredExtensions: [Extension] {
        if searchText.isEmpty { return extensions }
        return extensions.filter { 
            $0.name.localizedCaseInsensitiveContains(searchText) || 
            $0.pkgName.localizedCaseInsensitiveContains(searchText) 
        }
    }
    
    var body: some View {
        ScrollView {
            if loading {
                ProgressView()
                    .padding(.top, 50)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(filteredExtensions) { ext in
                        HStack {
                            AsyncImage(url: NetworkManager.shared.fullUrl(from: ext.iconUrl ?? "")) { image in
                                image.resizable()
                            } placeholder: {
                                Color.gray.opacity(0.3)
                            }
                            .frame(width: 40, height: 40)
                            .cornerRadius(8)
                            
                            VStack(alignment: .leading) {
                                Text(ext.name)
                                    .foregroundColor(.white)
                                    .font(.headline)
                                Text(ext.pkgName)
                                    .foregroundColor(.gray)
                                    .font(.caption)
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                toggleExtension(ext)
                            }) {
                                Text(ext.isInstalled ? "INSTALLED" : "INSTALL")
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(ext.isInstalled ? Color.green.opacity(0.2) : Color.blue)
                                    .foregroundColor(ext.isInstalled ? .green : .white)
                                    .cornerRadius(16)
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(12)
                        .liquidGlass(cornerRadius: 12)
                    }
                }
                .padding()
            }
        }
        .task {
            await loadExtensions()
        }
    }
    
    func loadExtensions() async {
        do {
            extensions = try await NetworkManager.shared.fetchExtensions()
            loading = false
        } catch {
            print("Error loading extensions: \(error)")
            loading = false
        }
    }
    
    func toggleExtension(_ ext: Extension) {
        Task {
            do {
                if ext.isInstalled {
                    try await NetworkManager.shared.uninstallExtension(pkgName: ext.pkgName)
                } else {
                    try await NetworkManager.shared.installExtension(pkgName: ext.pkgName)
                }
                // Reload extensions after install/uninstall
                await loadExtensions()
            } catch {
                print("Error toggling extension: \(error)")
            }
        }
    }
}
