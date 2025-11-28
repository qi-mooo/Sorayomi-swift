import Foundation
import SwiftUI

class Logger: ObservableObject {
    static let shared = Logger()
    
    @Published var logs: [LogEntry] = []
    private let maxLogs = 500
    
    struct LogEntry: Identifiable {
        let id = UUID()
        let timestamp: Date
        let level: LogLevel
        let message: String
        let file: String
        let function: String
        
        var formattedMessage: String {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm:ss.SSS"
            let time = formatter.string(from: timestamp)
            return "[\(time)] [\(level.emoji) \(level.rawValue)] \(message)"
        }
    }
    
    enum LogLevel: String {
        case debug = "DEBUG"
        case info = "INFO"
        case warning = "WARNING"
        case error = "ERROR"
        
        var emoji: String {
            switch self {
            case .debug: return "🔍"
            case .info: return "ℹ️"
            case .warning: return "⚠️"
            case .error: return "❌"
            }
        }
    }
    
    private init() {}
    
    func log(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function) {
        let entry = LogEntry(
            timestamp: Date(),
            level: level,
            message: message,
            file: (file as NSString).lastPathComponent,
            function: function
        )
        
        DispatchQueue.main.async {
            self.logs.append(entry)
            if self.logs.count > self.maxLogs {
                self.logs.removeFirst(self.logs.count - self.maxLogs)
            }
        }
        
        // Also print to console
        print(entry.formattedMessage)
    }
    
    func debug(_ message: String, file: String = #file, function: String = #function) {
        log(message, level: .debug, file: file, function: function)
    }
    
    func info(_ message: String, file: String = #file, function: String = #function) {
        log(message, level: .info, file: file, function: function)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function) {
        log(message, level: .warning, file: file, function: function)
    }
    
    func error(_ message: String, file: String = #file, function: String = #function) {
        log(message, level: .error, file: file, function: function)
    }
    
    func exportLogs() -> String {
        return logs.map { $0.formattedMessage }.joined(separator: "\n")
    }
    
    func clear() {
        DispatchQueue.main.async {
            self.logs.removeAll()
        }
    }
}
