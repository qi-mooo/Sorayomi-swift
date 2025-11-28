import SwiftUI

struct LogsView: View {
    @StateObject private var logger = Logger.shared
    @State private var showShareSheet = false
    @State private var searchText = ""
    
    var filteredLogs: [Logger.LogEntry] {
        if searchText.isEmpty {
            return logger.logs
        }
        return logger.logs.filter { $0.message.localizedCaseInsensitiveContains(searchText) }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                if logger.logs.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No logs yet")
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredLogs.reversed()) { log in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(log.level.emoji)
                                    Text(log.level.rawValue)
                                        .font(.caption)
                                        .bold()
                                        .foregroundColor(logColor(for: log.level))
                                    Spacer()
                                    Text(log.timestamp, style: .time)
                                        .font(.caption2)
                                        .foregroundColor(.gray)
                                }
                                
                                Text(log.message)
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundColor(.white)
                                
                                Text("\(log.file) - \(log.function)")
                                    .font(.caption2)
                                    .foregroundColor(.gray)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .listStyle(.plain)
                    .searchable(text: $searchText, prompt: "Search logs")
                }
            }
            .navigationTitle("Logs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            showShareSheet = true
                        }) {
                            Label("Export Logs", systemImage: "square.and.arrow.up")
                        }
                        
                        Button(role: .destructive, action: {
                            logger.clear()
                        }) {
                            Label("Clear Logs", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .background(Color.black)
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(items: [logger.exportLogs()])
            }
        }
    }
    
    func logColor(for level: Logger.LogLevel) -> Color {
        switch level {
        case .debug: return .blue
        case .info: return .green
        case .warning: return .orange
        case .error: return .red
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
