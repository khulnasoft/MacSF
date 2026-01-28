//
//  PersistenceMonitor.swift
//  Macsf
//
//  Persistence monitoring system inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import Foundation
import Combine

// MARK: - Base Persistence Monitor
class PersistenceMonitor: ObservableObject {
    let type: PersistenceType
    var isActive: Bool = false
    var eventHandler: ((PersistenceEvent) -> Void)?
    
    init(type: PersistenceType) {
        self.type = type
    }
    
    func start(eventHandler: @escaping (PersistenceEvent) -> Void) {
        self.eventHandler = eventHandler
        isActive = true
        startMonitoring()
    }
    
    func stop() {
        isActive = false
        stopMonitoring()
    }
    
    // Override in subclasses
    func startMonitoring() {
        // Implementation in subclasses
    }
    
    func stopMonitoring() {
        // Implementation in subclasses
    }
    
    protected func createEvent(
        processName: String,
        processPath: String,
        processId: Int32,
        filePath: String? = nil,
        command: String? = nil,
        arguments: [String]? = nil,
        parentProcess: String? = nil,
        affectedPaths: [String] = [],
        eventDetails: [String: String] = [:]
    ) -> PersistenceEvent {
        
        let userName = NSUserName()
        let signerInfo = getCodeSigningInfo(for: processPath)
        
        return PersistenceEvent(
            type: type,
            processName: processName,
            processPath: processPath,
            processId: processId,
            filePath: filePath,
            userName: userName,
            signerInfo: signerInfo,
            command: command,
            arguments: arguments,
            parentProcess: parentProcess,
            affectedPaths: affectedPaths,
            eventDetails: eventDetails
        )
    }
    
    protected func getCodeSigningInfo(for path: String) -> CodeSigningInfo? {
        // In a real implementation, this would use Security framework to check code signing
        // For now, return a basic implementation
        let url = URL(fileURLWithPath: path)
        
        // Check if it's an Apple system binary
        if path.hasPrefix("/System/") || path.hasPrefix("/usr/") {
            return CodeSigningInfo(
                signer: .apple,
                teamId: nil,
                certificateId: nil,
                isValid: true
            )
        }
        
        // Check if it's in Applications (likely signed)
        if path.contains("/Applications/") {
            return CodeSigningInfo(
                signer: .developer,
                teamId: "UNKNOWN",
                certificateId: "UNKNOWN",
                isValid: true
            )
        }
        
        // Default to unsigned
        return nil
    }
    
    protected func notifyEvent(_ event: PersistenceEvent) {
        DispatchQueue.main.async {
            self.eventHandler?(event)
        }
    }
}

// MARK: - Launchd Monitor
class LaunchdMonitor: PersistenceMonitor {
    private var fileMonitor: FileMonitor?
    private let launchdPaths = [
        "/System/Library/LaunchDaemons/",
        "/System/Library/LaunchAgents/",
        "/Library/LaunchDaemons/",
        "/Library/LaunchAgents/",
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/").path
    ]
    
    override init() {
        super.init(type: .launchd)
    }
    
    override func startMonitoring() {
        fileMonitor = FileMonitor()
        
        for path in launchdPaths {
            fileMonitor?.startMonitoring(path: path) { [weak self] filePath, eventType in
                self?.handleLaunchdEvent(filePath: filePath, eventType: eventType)
            }
        }
    }
    
    override func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
    }
    
    private func handleLaunchdEvent(filePath: String, eventType: FileMonitor.EventType) {
        // Get current process information
        let processInfo = ProcessInfo.processInfo
        let processName = (filePath as NSString).lastPathComponent
        let processPath = filePath
        
        let event = createEvent(
            processName: processName,
            processPath: processPath,
            processId: Int32(processInfo.processIdentifier),
            filePath: filePath,
            eventDetails: [
                "eventType": eventType.rawValue,
                "launchdPath": filePath
            ]
        )
        
        notifyEvent(event)
    }
}

// MARK: - Login Item Monitor
class LoginItemMonitor: PersistenceMonitor {
    private var fileMonitor: FileMonitor?
    private let loginItemPaths = [
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Preferences/com.apple.loginitems.plist").path,
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/com.apple.backgroundtaskmanagementagent").path
    ]
    
    override init() {
        super.init(type: .loginItem)
    }
    
    override func startMonitoring() {
        fileMonitor = FileMonitor()
        
        for path in loginItemPaths {
            if FileManager.default.fileExists(atPath: path) {
                fileMonitor?.startMonitoring(path: path) { [weak self] filePath, eventType in
                    self?.handleLoginItemEvent(filePath: filePath, eventType: eventType)
                }
            }
        }
    }
    
    override func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
    }
    
    private func handleLoginItemEvent(filePath: String, eventType: FileMonitor.EventType) {
        let processInfo = ProcessInfo.processInfo
        let processName = "Login Item"
        let processPath = filePath
        
        let event = createEvent(
            processName: processName,
            processPath: processPath,
            processId: Int32(processInfo.processIdentifier),
            filePath: filePath,
            eventDetails: [
                "eventType": eventType.rawValue,
                "loginItemPath": filePath
            ]
        )
        
        notifyEvent(event)
    }
}

// MARK: - Cron Job Monitor
class CronJobMonitor: PersistenceMonitor {
    private var fileMonitor: FileMonitor?
    private let cronPaths = [
        "/etc/crontab",
        "/usr/lib/cron/tabs/",
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".crontab").path
    ]
    
    override init() {
        super.init(type: .cronJob)
    }
    
    override func startMonitoring() {
        fileMonitor = FileMonitor()
        
        for path in cronPaths {
            if FileManager.default.fileExists(atPath: path) {
                fileMonitor?.startMonitoring(path: path) { [weak self] filePath, eventType in
                    self?.handleCronJobEvent(filePath: filePath, eventType: eventType)
                }
            }
        }
    }
    
    override func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
    }
    
    private func handleCronJobEvent(filePath: String, eventType: FileMonitor.EventType) {
        let processInfo = ProcessInfo.processInfo
        let processName = "Cron Job"
        let processPath = filePath
        
        let event = createEvent(
            processName: processName,
            processPath: processPath,
            processId: Int32(processInfo.processIdentifier),
            filePath: filePath,
            command: readCronCommand(from: filePath),
            eventDetails: [
                "eventType": eventType.rawValue,
                "cronPath": filePath
            ]
        )
        
        notifyEvent(event)
    }
    
    private func readCronCommand(from path: String) -> String? {
        do {
            let content = try String(contentsOfFile: path)
            let lines = content.components(separatedBy: .newlines)
            return lines.first { !$0.hasPrefix("#") && !$0.isEmpty }
        } catch {
            return nil
        }
    }
}

// MARK: - Kernel Extension Monitor
class KextMonitor: PersistenceMonitor {
    private var fileMonitor: FileMonitor?
    private let kextPaths = [
        "/System/Library/Extensions/",
        "/Library/Extensions/"
    ]
    
    override init() {
        super.init(type: .kext)
    }
    
    override func startMonitoring() {
        fileMonitor = FileMonitor()
        
        for path in kextPaths {
            fileMonitor?.startMonitoring(path: path) { [weak self] filePath, eventType in
                self?.handleKextEvent(filePath: filePath, eventType: eventType)
            }
        }
    }
    
    override func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
    }
    
    private func handleKextEvent(filePath: String, eventType: FileMonitor.EventType) {
        let processInfo = ProcessInfo.processInfo
        let processName = (filePath as NSString).deletingPathExtension
        let processPath = filePath
        
        let event = createEvent(
            processName: processName,
            processPath: processPath,
            processId: Int32(processInfo.processIdentifier),
            filePath: filePath,
            eventDetails: [
                "eventType": eventType.rawValue,
                "kextPath": filePath
            ]
        )
        
        notifyEvent(event)
    }
}

// MARK: - Background Task Monitor
class BtmMonitor: PersistenceMonitor {
    private var fileMonitor: FileMonitor?
    private let btmPaths = [
        "/Library/LaunchDaemons/",
        "/Library/LaunchAgents/",
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/").path
    ]
    
    override init() {
        super.init(type: .btm)
    }
    
    override func startMonitoring() {
        fileMonitor = FileMonitor()
        
        for path in btmPaths {
            fileMonitor?.startMonitoring(path: path) { [weak self] filePath, eventType in
                self?.handleBtmEvent(filePath: filePath, eventType: eventType)
            }
        }
    }
    
    override func stopMonitoring() {
        fileMonitor?.stop()
        fileMonitor = nil
    }
    
    private func handleBtmEvent(filePath: String, eventType: FileMonitor.EventType) {
        let processInfo = ProcessInfo.processInfo
        let processName = (filePath as NSString).lastPathComponent
        let processPath = filePath
        
        let event = createEvent(
            processName: processName,
            processPath: processPath,
            processId: Int32(processInfo.processIdentifier),
            filePath: filePath,
            eventDetails: [
                "eventType": eventType.rawValue,
                "btmPath": filePath
            ]
        )
        
        notifyEvent(event)
    }
}

// MARK: - Process Monitor
class ProcessMonitor: PersistenceMonitor {
    private var processMonitor: ProcessMonitor?
    private var timer: Timer?
    
    override init() {
        super.init(type: .process)
    }
    
    override func startMonitoring() {
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.checkProcesses()
        }
    }
    
    override func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
    
    private func checkProcesses() {
        let processInfo = ProcessInfo.processInfo
        let runningProcesses = processInfo.runningProcesses
        
        for process in runningProcesses {
            // Check for suspicious processes
            if isSuspiciousProcess(process.processName) {
                let event = createEvent(
                    processName: process.processName,
                    processPath: process.processPath ?? "",
                    processId: Int32(process.processIdentifier),
                    eventDetails: [
                        "suspiciousActivity": "true",
                        "processName": process.processName
                    ]
                )
                
                notifyEvent(event)
            }
        }
    }
    
    private func isSuspiciousProcess(_ processName: String) -> Bool {
        // Define suspicious process patterns
        let suspiciousPatterns = [
            "hidden",
            "stealth",
            "backdoor",
            "keylogger",
            "rootkit"
        ]
        
        let lowercasedName = processName.lowercased()
        return suspiciousPatterns.contains { lowercasedName.contains($0) }
    }
}

// MARK: - File Monitor
class FileMonitor {
    enum EventType: String {
        case created = "created"
        case modified = "modified"
        case deleted = "deleted"
    }
    
    private var monitors: [String: DispatchSourceFileSystemObject] = [:]
    private let queue = DispatchQueue(label: "com.macsf.filemonitor", attributes: .concurrent)
    
    func startMonitoring(path: String, eventHandler: @escaping (String, EventType) -> Void) {
        guard FileManager.default.fileExists(atPath: path) else { return }
        
        let fileDescriptor = open(path, O_EVTONLY)
        guard fileDescriptor != -1 else { return }
        
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: [.write, .delete],
            queue: queue
        )
        
        source.setEventHandler { [weak self] in
            let event = source.data
            
            if event.contains(.write) {
                eventHandler(path, .modified)
            } else if event.contains(.delete) {
                eventHandler(path, .deleted)
            }
        }
        
        source.setCancelHandler {
            close(fileDescriptor)
        }
        
        source.resume()
        monitors[path] = source
    }
    
    func stopMonitoring(path: String) {
        if let source = monitors[path] {
            source.cancel()
            monitors.removeValue(forKey: path)
        }
    }
    
    func stop() {
        for (_, source) in monitors {
            source.cancel()
        }
        monitors.removeAll()
    }
}

// MARK: - Process Info Extension
extension ProcessInfo {
    struct RunningProcess {
        let processName: String
        let processPath: String?
        let processIdentifier: Int32
    }
    
    func getRunningProcesses() -> [RunningProcess] {
        var processes: [RunningProcess] = []
        
        let task = Process()
        task.launchPath = "/bin/ps"
        task.arguments = ["-axo", "pid,comm"]
        
        let pipe = Pipe()
        task.standardOutput = pipe
        task.launch()
        
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: data, encoding: .utf8) ?? ""
        
        let lines = output.components(separatedBy: .newlines)
        for line in lines.dropFirst() {
            let components = line.trimmingCharacters(in: .whitespaces).components(separatedBy: .whitespaces)
            if components.count >= 2 {
                let pid = Int32(components[0]) ?? 0
                let name = components[1]
                processes.append(RunningProcess(processName: name, processPath: nil, processIdentifier: pid))
            }
        }
        
        return processes
    }
}
