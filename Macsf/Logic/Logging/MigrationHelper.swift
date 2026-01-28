//
//  MigrationHelper.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Migration Helper
class MigrationHelper {
    static let shared = MigrationHelper()
    
    private init() {}
    
    // MARK: - Migration Functions
    
    /// Migrates existing printOS calls to the new logging system
    /// This function can be used to gradually replace printOS calls with proper logging
    static func migratePrintOS(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
        // Check if the message looks like an error
        let lowercasedMessage = message.lowercased()
        let isError = lowercasedMessage.contains("error") || lowercasedMessage.contains("failed") || lowercasedMessage.contains("exception")
        let isWarning = lowercasedMessage.contains("warning") || lowercasedMessage.contains("deprecated")
        
        let determinedLevel: LogLevel
        if isError {
            determinedLevel = .error
        } else if isWarning {
            determinedLevel = .warning
        } else {
            determinedLevel = level
        }
        
        // Use the new logging system
        LoggerManager.log(determinedLevel, message: message, file: file, function: function, line: line)
    }
    
    /// Creates a performance logger for common operations
    static func logPerformance(_ operation: String, block: () throws -> Void) rethrows {
        let perfLogger = PerformanceLogger(operation: operation)
        do {
            try block()
            perfLogger.complete()
        } catch {
            perfLogger.fail(error: error)
            throw error
        }
    }
    
    /// Creates an async performance logger
    static func logPerformanceAsync(_ operation: String, block: () async throws -> Void) async rethrows {
        let perfLogger = PerformanceLogger(operation: operation)
        do {
            try await block()
            perfLogger.complete()
        } catch {
            perfLogger.fail(error: error)
            throw error
        }
    }
    
    /// Logs file operations with context
    static func logFileOperation(_ operation: String, path: String, success: Bool = true, error: Error? = nil) {
        let url = URL(fileURLWithPath: path)
        url.logFileOperation(operation, success: success, error: error)
    }
    
    /// Logs batch operations
    static func createBatchLogger(operation: String, totalItems: Int) -> BatchOperationLogger {
        return BatchOperationLogger(operation: operation, totalItems: totalItems)
    }
}

// MARK: - Enhanced printOS Replacement
/// Enhanced version of printOS that uses the new logging system
/// This can be used as a drop-in replacement for existing printOS calls
func printOSEnhanced(_ message: String, level: LogLevel = .info, file: String = #file, function: String = #function, line: Int = #line) {
    MigrationHelper.migratePrintOS(message, level: level, file: file, function: function, line: line)
}

// MARK: - Common Operation Loggers
extension MigrationHelper {
    
    /// Logs app loading operations
    static func logAppLoading(appCount: Int, duration: TimeInterval) {
        LogInfo("Loaded \(appCount) apps in \(String(format: "%.3f", duration))s")
    }
    
    /// Logs file search operations
    static func logFileSearch(query: String, results: Int, duration: TimeInterval) {
        LogInfo("File search '\(query)' found \(results) results in \(String(format: "%.3f", duration))s")
    }
    
    /// Logs deletion operations
    static func logDeletion(fileCount: Int, totalSize: Int64, duration: TimeInterval) {
        let sizeString = ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
        LogInfo("Deleted \(fileCount) files (\(sizeString)) in \(String(format: "%.3f", duration))s")
    }
    
    /// Logs update operations
    static func logUpdateOperation(operation: String, appCount: Int, successCount: Int, failureCount: Int) {
        LogInfo("Update \(operation): \(successCount)/\(appCount) successful, \(failureCount) failed")
    }
    
    /// Logs permission operations
    static func logPermissionOperation(_ operation: String, granted: Bool) {
        let status = granted ? "granted" : "denied"
        LogInfo("Permission \(operation) \(status)")
    }
}

// MARK: - Integration Extensions
extension AppState {
    /// Enhanced state change logging
    func logStateChangeEnhanced(_ change: String) {
        LogDebug("AppState changed: \(change)")
    }
    
    /// Enhanced user action logging
    func logUserActionEnhanced(_ action: String, details: String = "") {
        let message = details.isEmpty ? "User action: \(action)" : "User action: \(action) - \(details)"
        LogInfo(message)
    }
}

// MARK: - Batch Operation Extensions
extension Array {
    /// Logs batch processing with progress
    func processWithLogging<T>(operation: String, transform: (Element) throws -> T) rethrows -> [T] {
        let batchLogger = MigrationHelper.createBatchLogger(operation: operation, totalItems: self.count)
        var results: [T] = []
        
        for (index, item) in self.enumerated() {
            do {
                let result = try transform(item)
                results.append(result)
                batchLogger.itemCompleted(itemInfo: "Processed item \(index + 1)")
            } catch {
                batchLogger.fail(error: error)
                throw error
            }
        }
        
        batchLogger.complete()
        return results
    }
}

// MARK: - Error Handling Integration
extension Error {
    /// Enhanced error reporting with automatic categorization
    func reportEnhanced(context: String = "", userInfo: [String: Any] = [:]) {
        // Add automatic categorization based on error content
        var enhancedUserInfo = userInfo
        
        if let nsError = self as NSError? {
            enhancedUserInfo["domain"] = nsError.domain
            enhancedUserInfo["code"] = nsError.code
            
            // Auto-categorize based on domain
            switch nsError.domain {
            case "NSCocoaErrorDomain":
                enhancedUserInfo["autoCategory"] = "File System"
            case "NSPOSIXErrorDomain":
                enhancedUserInfo["autoCategory"] = "System"
            default:
                enhancedUserInfo["autoCategory"] = "Unknown"
            }
        }
        
        ErrorManager.shared.report(self, context: context, userInfo: enhancedUserInfo)
    }
}

// MARK: - Migration Script Helper
struct MigrationScript {
    
    /// Generates migration suggestions for printOS calls
    static func generateMigrationSuggestions(for filePath: String) -> [String] {
        var suggestions: [String] = []
        
        // This would be used by a script to analyze code and suggest migrations
        suggestions.append("""
        // Replace: printOS("message")
        // With: LogInfo("message")
        // Or for errors: LogError("message", error: error)
        """)
        
        suggestions.append("""
        // For performance logging:
        // Old:
        // let startTime = Date()
        // ... operation ...
        // let duration = Date().timeIntervalSince(startTime)
        // printOS("Operation took \\(duration)s")
        
        // New:
        // MigrationHelper.logPerformance("operation") {
        //     ... operation ...
        // }
        """)
        
        suggestions.append("""
        // For batch operations:
        // Old:
        // for item in items {
        //     ... process item ...
        // }
        
        // New:
        // let batchLogger = MigrationHelper.createBatchLogger(operation: "processing", totalItems: items.count)
        // for item in items {
        //     ... process item ...
        //     batchLogger.itemCompleted()
        // }
        // batchLogger.complete()
        """)
        
        return suggestions
    }
    
    /// Creates a migration report
    static func createMigrationReport() -> String {
        return """
        # MacSF Logging System Migration Report
        
        ## Overview
        The new logging system provides:
        - Configurable log levels (debug, info, warning, error)
        - Both console and file logging
        - Structured error reporting with categorization
        - Performance logging utilities
        - Batch operation tracking
        
        ## Migration Steps
        
        ### 1. Immediate (Drop-in Replacement)
        Replace `printOS("message")` with `printOSEnhanced("message")`
        
        ### 2. Recommended (Proper Logging)
        Replace with appropriate log level:
        - `LogDebug("debug info")`
        - `LogInfo("general info")`
        - `LogWarning("warning")`
        - `LogError("error", error: error)`
        
        ### 3. Enhanced Features
        - Use `MigrationHelper.logPerformance()` for timing operations
        - Use `BatchOperationLogger` for batch operations
        - Use `ErrorManager.shared.report()` for structured error reporting
        
        ## Benefits
        - Configurable log levels reduce noise in production
        - File logging for debugging user issues
        - Structured error reporting with recovery suggestions
        - Performance tracking and optimization insights
        - Better debugging with file/line information
        """
    }
}
