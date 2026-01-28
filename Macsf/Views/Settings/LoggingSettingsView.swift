//
//  LoggingSettingsView.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import SwiftUI

struct LoggingSettingsView: View {
    @StateObject private var loggerSettings = LoggerSettings.shared
    @State private var showingExportSheet = false
    @State private var showingClearAlert = false
    @State private var exportedLogURL: URL?
    
    var body: some View {
        Form {
            // MARK: - Log Level Section
            Section("Log Level") {
                Picker("Minimum Log Level", selection: $loggerSettings.logLevel) {
                    ForEach(LogLevel.allCases, id: \.self) { level in
                        HStack {
                            Text(level.emoji)
                            Text(level.prefix.capitalized)
                        }
                        .tag(level)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                
                Text("Only logs at or above this level will be recorded")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // MARK: - Logging Output Section
            Section("Logging Output") {
                Toggle("Enable Console Logging", isOn: $loggerSettings.enableConsoleLogging)
                Toggle("Enable File Logging", isOn: $loggerSettings.enableFileLogging)
                Toggle("Include File Information", isOn: $loggerSettings.includeFileInfo)
                
                if loggerSettings.includeFileInfo {
                    Text("Includes file name, function, and line number in log entries")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            // MARK: - File Management Section
            if loggerSettings.enableFileLogging {
                Section("File Management") {
                    HStack {
                        Text("Maximum Log Files")
                        Spacer()
                        TextField("Files", value: $loggerSettings.maxLogFiles, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                    
                    HStack {
                        Text("Maximum File Size (MB)")
                        Spacer()
                        TextField("Size", value: $loggerSettings.maxLogFileSize, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)
                    }
                }
            }
            
            // MARK: - Log Management Section
            Section("Log Management") {
                Button("Export Logs") {
                    exportLogs()
                }
                
                Button("Clear Logs") {
                    showingClearAlert = true
                }
                .foregroundColor(.red)
                
                if loggerSettings.enableFileLogging {
                    Button("Show Log Files") {
                        showLogFiles()
                    }
                }
            }
            
            // MARK: - Statistics Section
            if loggerSettings.enableFileLogging {
                Section("Statistics") {
                    LogStatisticsView()
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Logging Settings")
        .sheet(isPresented: $showingExportSheet) {
            if let url = exportedLogURL {
                ExportSuccessView(url: url)
            }
        }
        .alert("Clear Logs", isPresented: $showingClearAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear", role: .destructive) {
                loggerSettings.clearLogs()
            }
        } message: {
            Text("This will permanently delete all log files. This action cannot be undone.")
        }
    }
    
    private func exportLogs() {
        exportedLogURL = loggerSettings.exportLogs()
        if exportedLogURL != nil {
            showingExportSheet = true
        }
    }
    
    private func showLogFiles() {
        let logFiles = loggerSettings.getLogFiles()
        if let firstFile = logFiles.first {
            NSWorkspace.shared.selectFile(firstFile.path, inFileViewerRootedAtPath: firstFile.deletingLastPathComponent().path)
        }
    }
}

// MARK: - Log Statistics View
struct LogStatisticsView: View {
    @State private var statistics: CacheStatistics?
    @State private var logFiles: [URL] = []
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let stats = statistics {
                HStack {
                    Text("Total Cache Size:")
                    Spacer()
                    Text(stats.totalSize)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Disk Cache Size:")
                    Spacer()
                    Text(stats.diskSizeFormatted)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Disk Entries:")
                    Spacer()
                    Text("\(stats.diskEntries)")
                        .foregroundColor(.secondary)
                }
            }
            
            HStack {
                Text("Log Files:")
                Spacer()
                Text("\(logFiles.count)")
                    .foregroundColor(.secondary)
            }
        }
        .onAppear {
            loadStatistics()
        }
    }
    
    private func loadStatistics() {
        statistics = MetadataCache.shared.getCacheStatistics()
        logFiles = LoggerSettings.shared.getLogFiles()
    }
}

// MARK: - Export Success View
struct ExportSuccessView: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.green)
            
            Text("Logs Exported Successfully")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("The logs have been exported to:")
                .foregroundColor(.secondary)
            
            Text(url.lastPathComponent)
                .font(.caption)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
            
            HStack(spacing: 20) {
                Button("Show in Finder") {
                    NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: url.deletingLastPathComponent().path)
                }
                
                Button("Done") {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(30)
        .frame(width: 400)
    }
}

// MARK: - Preview
#Preview {
    NavigationView {
        LoggingSettingsView()
    }
}
