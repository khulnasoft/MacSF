//
//  Logger.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Log Levels
enum LogLevel: Int, CaseIterable, Comparable {
    case debug = 0
    case info = 1
    case warning = 2
    case error = 3
    
    var emoji: String {
        switch self {
        case .debug: return "🔍"
        case .info: return "ℹ️"
        case .warning: return "⚠️"
        case .error: return "❌"
        }
    }
    
    var prefix: String {
        switch self {
        case .debug: return "DEBUG"
        case .info: return "INFO"
        case .warning: return "WARNING"
        case .error: return "ERROR"
        }
    }
    
    static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Logger Protocol
protocol Logger {
    func log(_ level: LogLevel, message: String, error: Error?, file: String, function: String, line: Int)
    func debug(_ message: String, file: String, function: String, line: Int)
    func info(_ message: String, file: String, function: String, line: Int)
    func warning(_ message: String, file: String, function: String, line: Int)
    func error(_ message: String, error: Error?, file: String, function: String, line: Int)
}

// MARK: - Default Logger Implementation
extension Logger {
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.debug, message: message, error: nil, file: file, function: function, line: line)
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.info, message: message, error: nil, file: file, function: function, line: line)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        log(.warning, message: message, error: nil, file: file, function: function, line: line)
    }
    
    func error(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        log(.error, message: message, error: error, file: file, function: function, line: line)
    }
}

// MARK: - Console Logger
class ConsoleLogger: Logger {
    private let minLevel: LogLevel
    private let includeFileInfo: Bool
    
    init(minLevel: LogLevel = .info, includeFileInfo: Bool = false) {
        self.minLevel = minLevel
        self.includeFileInfo = includeFileInfo
    }
    
    func log(_ level: LogLevel, message: String, error: Error?, file: String, function: String, line: Int) {
        guard level >= minLevel else { return }
        
        var logMessage = "\(level.emoji) [\(level.prefix)] \(message)"
        
        if includeFileInfo {
            let fileName = URL(fileURLWithPath: file).lastPathComponent
            logMessage += " (\(fileName):\(line) \(function))"
        }
        
        if let error = error {
            logMessage += " - Error: \(error.localizedDescription)"
        }
        
        printOS(logMessage)
    }
}

// MARK: - File Logger
class FileLogger: Logger {
    private let fileURL: URL
    private let minLevel: LogLevel
    private let queue = DispatchQueue(label: "com.macsf.logger", qos: .utility)
    
    init(minLevel: LogLevel = .info) {
        self.minLevel = minLevel
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = documentsPath.appendingPathComponent("MacSF").appendingPathComponent("logs").appendingPathComponent("macsf.log")
        
        createLogFileIfNeeded()
    }
    
    private func createLogFileIfNeeded() {
        queue.async {
            do {
                try FileManager.default.createDirectory(at: self.fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                if !FileManager.default.fileExists(atPath: self.fileURL.path) {
                    try "".write(to: self.fileURL, atomically: true, encoding: .utf8)
                }
            } catch {
                printOS("Failed to create log file: \(error)")
            }
        }
    }
    
    func log(_ level: LogLevel, message: String, error: Error?, file: String, function: String, line: Int) {
        guard level >= minLevel else { return }
        
        queue.async {
            let timestamp = DateFormatter.logFormatter.string(from: Date())
            let fileName = URL(fileURLWithPath: file).lastPathComponent
            
            var logMessage = "[\(timestamp)] [\(level.prefix)] \(message) (\(fileName):\(line) \(function))"
            
            if let error = error {
                logMessage += " - Error: \(error.localizedDescription)"
            }
            
            logMessage += "\n"
            
            do {
                let fileHandle = try FileHandle(forWritingTo: self.fileURL)
                fileHandle.seekToEndOfFile()
                if let data = logMessage.data(using: .utf8) {
                    fileHandle.write(data)
                }
                fileHandle.closeFile()
            } catch {
                printOS("Failed to write to log file: \(error)")
            }
        }
    }
}

// MARK: - Composite Logger
class CompositeLogger: Logger {
    private let loggers: [Logger]
    
    init(loggers: [Logger]) {
        self.loggers = loggers
    }
    
    func log(_ level: LogLevel, message: String, error: Error?, file: String, function: String, line: Int) {
        loggers.forEach { logger in
            logger.log(level, message: message, error: error, file: file, function: function, line: line)
        }
    }
}

// MARK: - Logger Manager
class LoggerManager {
    static let shared = LoggerManager()
    
    private var logger: Logger
    
    private init() {
        #if DEBUG
        let consoleLogger = ConsoleLogger(minLevel: .debug, includeFileInfo: true)
        let fileLogger = FileLogger(minLevel: .debug)
        self.logger = CompositeLogger(loggers: [consoleLogger, fileLogger])
        #else
        let consoleLogger = ConsoleLogger(minLevel: .info, includeFileInfo: false)
        let fileLogger = FileLogger(minLevel: .info)
        self.logger = CompositeLogger(loggers: [consoleLogger, fileLogger])
        #endif
    }
    
    func setLogger(_ logger: Logger) {
        self.logger = logger
    }
    
    func log(_ level: LogLevel, message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        logger.log(level, message: message, error: error, file: file, function: function, line: line)
    }
    
    func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.debug(message, file: file, function: function, line: line)
    }
    
    func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.info(message, file: file, function: function, line: line)
    }
    
    func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
        logger.warning(message, file: file, function: function, line: line)
    }
    
    func error(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        logger.error(message, error: error, file: file, function: function, line: line)
    }
}

// MARK: - Global Logger Access
extension LoggerManager {
    @discardableResult
    static func debug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) -> LoggerManager {
        shared.debug(message, file: file, function: function, line: line)
        return shared
    }
    
    @discardableResult
    static func info(_ message: String, file: String = #file, function: String = #function, line: Int = #line) -> LoggerManager {
        shared.info(message, file: file, function: function, line: line)
        return shared
    }
    
    @discardableResult
    static func warning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) -> LoggerManager {
        shared.warning(message, file: file, function: function, line: line)
        return shared
    }
    
    @discardableResult
    static func error(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) -> LoggerManager {
        shared.error(message, error: error, file: file, function: function, line: line)
        return shared
    }
}

// MARK: - Date Formatter Extension
extension DateFormatter {
    static let logFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"
        return formatter
    }()
}

// MARK: - Convenience Global Functions
func LogDebug(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggerManager.debug(message, file: file, function: function, line: line)
}

func LogInfo(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggerManager.info(message, file: file, function: function, line: line)
}

func LogWarning(_ message: String, file: String = #file, function: String = #function, line: Int = #line) {
    LoggerManager.warning(message, file: file, function: function, line: line)
}

func LogError(_ message: String, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
    LoggerManager.error(message, error: error, file: file, function: function, line: line)
}
