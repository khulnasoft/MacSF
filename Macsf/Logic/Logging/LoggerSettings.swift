//
//  LoggerSettings.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Logger Settings
class LoggerSettings: ObservableObject {
    static let shared = LoggerSettings()
    
    @Published var logLevel: LogLevel {
        didSet {
            UserDefaults.standard.set(logLevel.rawValue, forKey: "logger.logLevel")
            updateLoggerConfiguration()
        }
    }
    
    @Published var enableFileLogging: Bool {
        didSet {
            UserDefaults.standard.set(enableFileLogging, forKey: "logger.enableFileLogging")
            updateLoggerConfiguration()
        }
    }
    
    @Published var enableConsoleLogging: Bool {
        didSet {
            UserDefaults.standard.set(enableConsoleLogging, forKey: "logger.enableConsoleLogging")
            updateLoggerConfiguration()
        }
    }
    
    @Published var includeFileInfo: Bool {
        didSet {
            UserDefaults.standard.set(includeFileInfo, forKey: "logger.includeFileInfo")
            updateLoggerConfiguration()
        }
    }
    
    @Published var maxLogFiles: Int {
        didSet {
            UserDefaults.standard.set(maxLogFiles, forKey: "logger.maxLogFiles")
        }
    }
    
    @Published var maxLogFileSize: Int // In MB
    {
        didSet {
            UserDefaults.standard.set(maxLogFileSize, forKey: "logger.maxLogFileSize")
        }
    }
    
    private init() {
        self.logLevel = LogLevel(rawValue: UserDefaults.standard.integer(forKey: "logger.logLevel")) ?? .info
        self.enableFileLogging = UserDefaults.standard.bool(forKey: "logger.enableFileLogging")
        self.enableConsoleLogging = UserDefaults.standard.object(forKey: "logger.enableConsoleLogging") as? Bool ?? true
        self.includeFileInfo = UserDefaults.standard.object(forKey: "logger.includeFileInfo") as? Bool ?? false
        self.maxLogFiles = UserDefaults.standard.object(forKey: "logger.maxLogFiles") as? Int ?? 5
        self.maxLogFileSize = UserDefaults.standard.object(forKey: "logger.maxLogFileSize") as? Int ?? 10
        
        updateLoggerConfiguration()
    }
    
    private func updateLoggerConfiguration() {
        var loggers: [Logger] = []
        
        if enableConsoleLogging {
            let consoleLogger = ConsoleLogger(minLevel: logLevel, includeFileInfo: includeFileInfo)
            loggers.append(consoleLogger)
        }
        
        if enableFileLogging {
            let fileLogger = FileLogger(minLevel: logLevel)
            loggers.append(fileLogger)
        }
        
        if loggers.isEmpty {
            // Fallback to console logger
            let consoleLogger = ConsoleLogger(minLevel: .error, includeFileInfo: false)
            loggers.append(consoleLogger)
        }
        
        LoggerManager.shared.setLogger(CompositeLogger(loggers: loggers))
    }
    
    // MARK: - Log Management
    func clearLogs() {
        Task {
            await LogFileManager.shared.clearLogs()
        }
    }
    
    func exportLogs() -> URL? {
        return LogFileManager.shared.exportLogs()
    }
    
    func getLogFiles() -> [URL] {
        return LogFileManager.shared.getLogFiles()
    }
}

// MARK: - Log File Manager
class LogFileManager {
    static let shared = LogFileManager()
    
    private let logsDirectory: URL
    
    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.logsDirectory = documentsPath.appendingPathComponent("MacSF").appendingPathComponent("logs")
    }
    
    func clearLogs() async {
        do {
            try FileManager.default.removeItem(at: logsDirectory)
            try FileManager.default.createDirectory(at: logsDirectory, withIntermediateDirectories: true)
            LogInfo("Logs cleared successfully")
        } catch {
            LogError("Failed to clear logs", error: error)
        }
    }
    
    func exportLogs() -> URL? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())
        
        let exportURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacSF_Logs_\(timestamp).zip")
        
        do {
            guard FileManager.default.fileExists(atPath: logsDirectory.path) else {
                LogWarning("No logs directory found for export")
                return nil
            }
            
            // Create zip file containing all logs
            let process = Process()
            process.launchPath = "/usr/bin/zip"
            process.arguments = ["-r", exportURL.path, "."]
            process.currentDirectoryPath = logsDirectory.path
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            try process.run()
            process.waitUntilExit()
            
            if process.terminationStatus == 0 {
                LogInfo("Logs exported successfully to \(exportURL.path)")
                return exportURL
            } else {
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                let output = String(data: data, encoding: .utf8) ?? "Unknown error"
                LogError("Failed to create zip file: \(output)")
                return nil
            }
        } catch {
            LogError("Failed to export logs", error: error)
            return nil
        }
    }
    
    func getLogFiles() -> [URL] {
        do {
            let logFiles = try FileManager.default.contentsOfDirectory(
                at: logsDirectory,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
            
            return logFiles.sorted { url1, url2 in
                let date1 = (try? url1.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                let date2 = (try? url2.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? Date.distantPast
                return date1 > date2
            }
        } catch {
            LogError("Failed to get log files", error: error)
            return []
        }
    }
    
    func rotateLogsIfNeeded() {
        let settings = LoggerSettings.shared
        let logFiles = getLogFiles()
        
        // Remove old log files if we exceed the maximum
        if logFiles.count > settings.maxLogFiles {
            let filesToRemove = Array(logFiles.dropFirst(settings.maxLogFiles))
            for file in filesToRemove {
                do {
                    try FileManager.default.removeItem(at: file)
                    LogInfo("Removed old log file: \(file.lastPathComponent)")
                } catch {
                    LogError("Failed to remove old log file: \(file.lastPathComponent)", error: error)
                }
            }
        }
        
        // Check file sizes
        for file in logFiles {
            do {
                let resourceValues = try file.resourceValues(forKeys: [.fileSizeKey])
                if let fileSize = resourceValues.fileSize {
                    let fileSizeMB = fileSize / (1024 * 1024)
                    if fileSizeMB > settings.maxLogFileSize {
                        try FileManager.default.removeItem(at: file)
                        LogInfo("Removed oversized log file: \(file.lastPathComponent) (\(fileSizeMB)MB)")
                    }
                }
            } catch {
                LogError("Failed to check log file size: \(file.lastPathComponent)", error: error)
            }
        }
    }
}
