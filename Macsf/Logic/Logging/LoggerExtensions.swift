//
//  LoggerExtensions.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Error Logging Extensions
extension Error {
    func logError(context: String = "", file: String = #file, function: String = #function, line: Int = #line) {
        let message = context.isEmpty ? "Error occurred" : "Error in \(context)"
        LogError(message, error: self, file: file, function: function, line: line)
    }
}

// MARK: - Operation Logging Extensions
extension Operation {
    func logStart(operation: String, file: String = #file, function: String = #function, line: Int = #line) {
        LogInfo("Starting \(operation)", file: file, function: function, line: line)
    }
    
    func logComplete(operation: String, file: String = #file, function: String = #function, line: Int = #line) {
        LogInfo("Completed \(operation)", file: file, function: function, line: line)
    }
    
    func logFail(operation: String, error: Error, file: String = #file, function: String = #function, line: Int = #line) {
        LogError("Failed \(operation)", error: error, file: file, function: function, line: line)
    }
}

// MARK: - File Operation Logging
extension URL {
    func logFileOperation(_ operation: String, success: Bool = true, error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        let status = success ? "successfully" : "failed"
        let message = "File \(operation) \(status): \(self.path)"
        
        if success {
            LogInfo(message, file: file, function: function, line: line)
        } else {
            LogError(message, error: error, file: file, function: function, line: line)
        }
    }
}

// MARK: - Performance Logging
class PerformanceLogger {
    private let operation: String
    private let startTime: Date
    private let file: String
    private let function: String
    private let line: Int
    
    init(operation: String, file: String = #file, function: String = #function, line: Int = #line) {
        self.operation = operation
        self.startTime = Date()
        self.file = file
        self.function = function
        self.line = line
        
        LogDebug("Started \(operation)", file: file, function: function, line: line)
    }
    
    func complete(additionalInfo: String = "") {
        let duration = Date().timeIntervalSince(startTime)
        let message = additionalInfo.isEmpty ? 
            "Completed \(operation) in \(String(format: "%.3f", duration))s" :
            "Completed \(operation) in \(String(format: "%.3f", duration))s - \(additionalInfo)"
        
        LogInfo(message, file: file, function: function, line: line)
    }
    
    func fail(error: Error, additionalInfo: String = "") {
        let duration = Date().timeIntervalSince(startTime)
        let message = additionalInfo.isEmpty ?
            "Failed \(operation) after \(String(format: "%.3f", duration))s" :
            "Failed \(operation) after \(String(format: "%.3f", duration))s - \(additionalInfo)"
        
        LogError(message, error: error, file: file, function: function, line: line)
    }
}

// MARK: - App State Logging
extension AppState {
    func logStateChange(_ change: String, file: String = #file, function: String = #function, line: Int = #line) {
        LogDebug("AppState changed: \(change)", file: file, function: function, line: line)
    }
    
    func logUserAction(_ action: String, file: String = #file, function: String = #function, line: Int = #line) {
        LogInfo("User action: \(action)", file: file, function: function, line: line)
    }
}

// MARK: - Migration Helper for Existing printOS calls
extension String {
    /// Replace existing printOS calls with proper logging
    /// Usage: "Some message".logInfo() or "Error message".logError(error)
    func logInfo(file: String = #file, function: String = #function, line: Int = #line) {
        LogInfo(self, file: file, function: function, line: line)
    }
    
    func logWarning(file: String = #file, function: String = #function, line: Int = #line) {
        LogWarning(self, file: file, function: function, line: line)
    }
    
    func logError(error: Error? = nil, file: String = #file, function: String = #function, line: Int = #line) {
        LogError(self, error: error, file: file, function: function, line: line)
    }
    
    func logDebug(file: String = #file, function: String = #function, line: Int = #line) {
        LogDebug(self, file: file, function: function, line: line)
    }
}

// MARK: - Batch Operations Logger
class BatchOperationLogger {
    private let operation: String
    private let totalItems: Int
    private var completedItems = 0
    private let startTime: Date
    private let file: String
    private let function: String
    private let line: Int
    
    init(operation: String, totalItems: Int, file: String = #file, function: String = #function, line: Int = #line) {
        self.operation = operation
        self.totalItems = totalItems
        self.startTime = Date()
        self.file = file
        self.function = function
        self.line = line
        
        LogInfo("Starting batch \(operation) with \(totalItems) items", file: file, function: function, line: line)
    }
    
    func itemCompleted(itemInfo: String = "") {
        completedItems += 1
        let percentage = Double(completedItems) / Double(totalItems) * 100
        
        if completedItems % max(1, totalItems / 10) == 0 || completedItems == totalItems {
            let message = itemInfo.isEmpty ?
                "Batch \(operation) progress: \(completedItems)/\(totalItems) (\(String(format: "%.1f", percentage))%)" :
                "Batch \(operation) progress: \(completedItems)/\(totalItems) (\(String(format: "%.1f", percentage))%) - \(itemInfo)"
            
            LogDebug(message, file: file, function: function, line: line)
        }
    }
    
    func complete() {
        let duration = Date().timeIntervalSince(startTime)
        LogInfo("Batch \(operation) completed: \(completedItems)/\(totalItems) items in \(String(format: "%.3f", duration))s", 
                file: file, function: function, line: line)
    }
    
    func fail(error: Error) {
        let duration = Date().timeIntervalSince(startTime)
        LogError("Batch \(operation) failed after \(completedItems)/\(totalItems) items in \(String(format: "%.3f", duration))s", 
                 error: error, file: file, function: function, line: line)
    }
}
