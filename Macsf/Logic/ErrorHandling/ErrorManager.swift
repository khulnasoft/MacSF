//
//  ErrorManager.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import Foundation

// MARK: - Error Categories
enum ErrorCategory: String, CaseIterable {
    case fileSystem = "File System"
    case network = "Network"
    case permission = "Permission"
    case validation = "Validation"
    case system = "System"
    case user = "User Action"
    case unknown = "Unknown"
    
    var emoji: String {
        switch self {
        case .fileSystem: return "📁"
        case .network: return "🌐"
        case .permission: return "🔒"
        case .validation: return "✅"
        case .system: return "⚙️"
        case .user: return "👤"
        case .unknown: return "❓"
        }
    }
}

// MARK: - Enhanced Error Types
enum MacSFError: Error, LocalizedError {
    // File System Errors
    case fileNotFound(String)
    case fileAccessDenied(String)
    case fileCorrupted(String)
    case insufficientDiskSpace(String, required: Int64, available: Int64)
    case invalidFileFormat(String)
    
    // Permission Errors
    case fullDiskAccessRequired
    case administratorPrivilegesRequired
    case helperToolInstallationFailed
    
    // Network Errors
    case networkUnavailable
    case downloadFailed(String)
    case apiError(String, statusCode: Int?)
    
    // Validation Errors
    case invalidAppBundle(String)
    case invalidPath(String)
    case missingRequiredData(String)
    
    // System Errors
    case operatingSystemNotSupported
    case incompatibleArchitecture
    case systemResourceUnavailable
    
    // User Action Errors
    case operationCancelled
    case invalidUserInput(String)
    case operationInProgress
    
    var category: ErrorCategory {
        switch self {
        case .fileNotFound, .fileAccessDenied, .fileCorrupted, .insufficientDiskSpace, .invalidFileFormat:
            return .fileSystem
        case .fullDiskAccessRequired, .administratorPrivilegesRequired, .helperToolInstallationFailed:
            return .permission
        case .networkUnavailable, .downloadFailed, .apiError:
            return .network
        case .invalidAppBundle, .invalidPath, .missingRequiredData:
            return .validation
        case .operatingSystemNotSupported, .incompatibleArchitecture, .systemResourceUnavailable:
            return .system
        case .operationCancelled, .invalidUserInput, .operationInProgress:
            return .user
        }
    }
    
    var errorDescription: String? {
        switch self {
        case .fileNotFound(let path):
            return "File not found: \(path)"
        case .fileAccessDenied(let path):
            return "Access denied to file: \(path)"
        case .fileCorrupted(let path):
            return "File appears to be corrupted: \(path)"
        case .insufficientDiskSpace(let path, let required, let available):
            let requiredGB = ByteCountFormatter.string(fromByteCount: required, countStyle: .file)
            let availableGB = ByteCountFormatter.string(fromByteCount: available, countStyle: .file)
            return "Insufficient disk space at \(path). Required: \(requiredGB), Available: \(availableGB)"
        case .invalidFileFormat(let format):
            return "Invalid file format: \(format)"
        case .fullDiskAccessRequired:
            return "Full Disk Access permission is required for this operation"
        case .administratorPrivilegesRequired:
            return "Administrator privileges are required for this operation"
        case .helperToolInstallationFailed:
            return "Failed to install privileged helper tool"
        case .networkUnavailable:
            return "Network connection is unavailable"
        case .downloadFailed(let url):
            return "Download failed: \(url)"
        case .apiError(let message, let statusCode):
            if let statusCode = statusCode {
                return "API error (\(statusCode)): \(message)"
            }
            return "API error: \(message)"
        case .invalidAppBundle(let path):
            return "Invalid app bundle: \(path)"
        case .invalidPath(let path):
            return "Invalid path: \(path)"
        case .missingRequiredData(let data):
            return "Missing required data: \(data)"
        case .operatingSystemNotSupported:
            return "This operating system version is not supported"
        case .incompatibleArchitecture:
            return "Incompatible system architecture"
        case .systemResourceUnavailable:
            return "Required system resource is unavailable"
        case .operationCancelled:
            return "Operation was cancelled by the user"
        case .invalidUserInput(let input):
            return "Invalid user input: \(input)"
        case .operationInProgress:
            return "Another operation is currently in progress"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .fileNotFound:
            return "Check if the file exists and the path is correct"
        case .fileAccessDenied:
            return "Check file permissions and try again"
        case .fileCorrupted:
            return "The file may be damaged. Try using a backup"
        case .insufficientDiskSpace:
            return "Free up disk space and try again"
        case .invalidFileFormat:
            return "Ensure the file is in the correct format"
        case .fullDiskAccessRequired:
            return "Grant Full Disk Access in System Preferences > Security & Privacy > Privacy"
        case .administratorPrivilegesRequired:
            return "Run the application with administrator privileges"
        case .helperToolInstallationFailed:
            return "Try reinstalling the application"
        case .networkUnavailable:
            return "Check your internet connection"
        case .downloadFailed:
            return "Check the URL and try again"
        case .apiError:
            return "Try again later or contact support"
        case .invalidAppBundle:
            return "Ensure the app bundle is complete and not corrupted"
        case .invalidPath:
            return "Check the path format and permissions"
        case .missingRequiredData:
            return "Provide all required information"
        case .operatingSystemNotSupported:
            return "Update to a supported macOS version"
        case .incompatibleArchitecture:
            return "Use the correct version for your Mac architecture"
        case .systemResourceUnavailable:
            return "Restart the application or your Mac"
        case .operationCancelled:
            return "The operation was cancelled. You can try again"
        case .invalidUserInput:
            return "Check your input and try again"
        case .operationInProgress:
            return "Wait for the current operation to complete"
        }
    }
}

// MARK: - Error Reporting
struct ErrorReport {
    let id: UUID
    let timestamp: Date
    let error: Error
    let category: ErrorCategory
    let context: String
    let userInfo: [String: Any]
    let stackTrace: [String]
    
    init(error: Error, context: String = "", userInfo: [String: Any] = [:]) {
        self.id = UUID()
        self.timestamp = Date()
        self.error = error
        self.category = (error as? MacSFError)?.category ?? .unknown
        self.context = context
        self.userInfo = userInfo
        self.stackTrace = Thread.callStackSymbols
    }
    
    var localizedDescription: String {
        return error.localizedDescription
    }
    
    var recoverySuggestion: String? {
        return (error as? MacSFError)?.recoverySuggestion ?? error.localizedDescription
    }
}

// MARK: - Error Manager
class ErrorManager {
    static let shared = ErrorManager()
    
    @Published private(set) var recentErrors: [ErrorReport] = []
    @Published private(set) var errorCounts: [ErrorCategory: Int] = [:]
    
    private let maxRecentErrors = 100
    private let errorReportURL: URL
    
    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.errorReportURL = documentsPath.appendingPathComponent("MacSF").appendingPathComponent("error_reports.json")
        
        loadErrorReports()
    }
    
    // MARK: - Error Reporting
    func report(_ error: Error, context: String = "", userInfo: [String: Any] = [:]) {
        let report = ErrorReport(error: error, context: context, userInfo: userInfo)
        
        DispatchQueue.main.async {
            self.addErrorReport(report)
        }
        
        // Log the error
        LogError("Error reported: \(report.localizedDescription)", error: error)
        
        // Save to file
        saveErrorReports()
    }
    
    private func addErrorReport(_ report: ErrorReport) {
        recentErrors.append(report)
        
        // Keep only recent errors
        if recentErrors.count > maxRecentErrors {
            recentErrors.removeFirst(recentErrors.count - maxRecentErrors)
        }
        
        // Update error counts
        errorCounts[report.category, default: 0] += 1
    }
    
    // MARK: - Error Analysis
    func getErrorSummary() -> [ErrorCategory: Int] {
        return errorCounts
    }
    
    func getErrorsForCategory(_ category: ErrorCategory) -> [ErrorReport] {
        return recentErrors.filter { $0.category == category }
    }
    
    func getMostCommonErrors(limit: Int = 10) -> [ErrorReport] {
        let errorGroups = Dictionary(grouping: recentErrors) { $0.error.localizedDescription }
        let sortedGroups = errorGroups.sorted { $0.value.count > $1.value.count }
        
        return sortedGroups.prefix(limit).flatMap { $0.value }
    }
    
    // MARK: - Error Recovery Suggestions
    func getRecoverySuggestions(for error: Error) -> [String] {
        var suggestions: [String] = []
        
        if let macSFError = error as? MacSFError {
            if let suggestion = macSFError.recoverySuggestion {
                suggestions.append(suggestion)
            }
        }
        
        // Add general suggestions based on error category
        let category = (error as? MacSFError)?.category ?? .unknown
        switch category {
        case .fileSystem:
            suggestions.append("Check file permissions and disk space")
            suggestions.append("Ensure the file is not in use by another application")
        case .permission:
            suggestions.append("Check System Preferences > Security & Privacy")
            suggestions.append("Try running the application with administrator privileges")
        case .network:
            suggestions.append("Check your internet connection")
            suggestions.append("Try again later")
        case .validation:
            suggestions.append("Double-check your input")
            suggestions.append("Ensure all required fields are filled")
        default:
            suggestions.append("Try restarting the application")
            suggestions.append("Contact support if the problem persists")
        }
        
        return Array(Set(suggestions)) // Remove duplicates
    }
    
    // MARK: - Persistence
    private func saveErrorReports() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(recentErrors)
            try data.write(to: errorReportURL)
        } catch {
            LogError("Failed to save error reports", error: error)
        }
    }
    
    private func loadErrorReports() {
        guard FileManager.default.fileExists(atPath: errorReportURL.path) else { return }
        
        do {
            let data = try Data(contentsOf: errorReportURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            recentErrors = try decoder.decode([ErrorReport].self, from: data)
            
            // Update error counts
            errorCounts.removeAll()
            for report in recentErrors {
                errorCounts[report.category, default: 0] += 1
            }
        } catch {
            LogError("Failed to load error reports", error: error)
        }
    }
    
    // MARK: - Error Management
    func clearErrorReports() {
        recentErrors.removeAll()
        errorCounts.removeAll()
        
        do {
            try FileManager.default.removeItem(at: errorReportURL)
        } catch {
            LogError("Failed to clear error reports", error: error)
        }
    }
    
    func exportErrorReports() -> URL? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = dateFormatter.string(from: Date())
        
        let exportURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("MacSF_ErrorReports_\(timestamp).json")
        
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = .prettyPrinted
            let data = try encoder.encode(recentErrors)
            try data.write(to: exportURL)
            
            LogInfo("Error reports exported to \(exportURL.path)")
            return exportURL
        } catch {
            LogError("Failed to export error reports", error: error)
            return nil
        }
    }
}

// MARK: - ErrorReport Codable Conformance
extension ErrorReport: Codable {
    enum CodingKeys: String, CodingKey {
        case id, timestamp, category, context, userInfo, stackTrace
        case errorType, errorDescription
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        timestamp = try container.decode(Date.self, forKey: .timestamp)
        category = try container.decode(ErrorCategory.self, forKey: .category)
        context = try container.decode(String.self, forKey: .context)
        userInfo = try container.decode([String: Any].self, forKey: .userInfo)
        stackTrace = try container.decode([String].self, forKey: .stackTrace)
        
        let errorType = try container.decode(String.self, forKey: .errorType)
        let errorDescription = try container.decode(String.self, forKey: .errorDescription)
        
        // Recreate error from stored information
        error = NSError(domain: "MacSF", code: -1, userInfo: [
            NSLocalizedDescriptionKey: errorDescription,
            "ErrorType": errorType
        ])
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(timestamp, forKey: .timestamp)
        try container.encode(category, forKey: .category)
        try container.encode(context, forKey: .context)
        try container.encode(userInfo, forKey: .userInfo)
        try container.encode(stackTrace, forKey: .stackTrace)
        
        try container.encode(String(describing: type(of: error)), forKey: .errorType)
        try container.encode(error.localizedDescription, forKey: .errorDescription)
    }
}

// MARK: - Convenience Extensions
extension Error {
    func report(context: String = "", userInfo: [String: Any] = [:]) {
        ErrorManager.shared.report(self, context: context, userInfo: userInfo)
    }
    
    var category: ErrorCategory {
        return (self as? MacSFError)?.category ?? .unknown
    }
    
    var recoverySuggestions: [String] {
        return ErrorManager.shared.getRecoverySuggestions(for: self)
    }
}
