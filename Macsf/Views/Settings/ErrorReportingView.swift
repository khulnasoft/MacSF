//
//  ErrorReportingView.swift
//  Macsf
//
//  Created by Code Review on 1/28/26.
//

import SwiftUI

struct ErrorReportingView: View {
    @StateObject private var errorManager = ErrorManager.shared
    @State private var selectedCategory: ErrorCategory?
    @State private var showingExportSheet = false
    @State private var showingClearAlert = false
    @State private var exportedErrorURL: URL?
    @State private var selectedError: ErrorReport?
    
    var body: some View {
        NavigationView {
            VStack {
                // MARK: - Error Summary
                errorSummarySection
                
                // MARK: - Error List
                errorListSection
            }
            .navigationTitle("Error Reporting")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Export Errors") {
                            exportErrors()
                        }
                        
                        Button("Clear All Errors") {
                            showingClearAlert = true
                        }
                        
                        Button("Refresh") {
                            // Errors are automatically updated through @Published
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingExportSheet) {
                if let url = exportedErrorURL {
                    ExportSuccessView(url: url)
                }
            }
            .sheet(item: $selectedError) { error in
                ErrorDetailView(error: error)
            }
            .alert("Clear All Errors", isPresented: $showingClearAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Clear", role: .destructive) {
                    errorManager.clearErrorReports()
                }
            } message: {
                Text("This will permanently delete all error reports. This action cannot be undone.")
            }
        }
    }
    
    // MARK: - Error Summary Section
    private var errorSummarySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Error Summary")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(ErrorCategory.allCases, id: \.self) { category in
                        ErrorCategoryCard(
                            category: category,
                            count: errorManager.errorCounts[category] ?? 0,
                            isSelected: selectedCategory == category
                        ) {
                            selectedCategory = selectedCategory == category ? nil : category
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Error List Section
    private var errorListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Errors")
                    .font(.headline)
                
                Spacer()
                
                if selectedCategory != nil {
                    Button("Clear Filter") {
                        selectedCategory = nil
                    }
                    .font(.caption)
                }
            }
            .padding(.horizontal)
            
            if filteredErrors.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.green)
                    
                    Text("No Errors")
                        .font(.title2)
                        .fontWeight(.semibold)
                    
                    Text("No errors have been reported")
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filteredErrors, id: \.id) { error in
                    ErrorRowView(error: error) {
                        selectedError = error
                    }
                }
                .listStyle(.plain)
            }
        }
    }
    
    private var filteredErrors: [ErrorReport] {
        if let category = selectedCategory {
            return errorManager.recentErrors.filter { $0.category == category }
        }
        return errorManager.recentErrors
    }
}

// MARK: - Error Category Card
struct ErrorCategoryCard: View {
    let category: ErrorCategory
    let count: Int
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        VStack(spacing: 8) {
            Text(category.emoji)
                .font(.title2)
            
            Text(category.rawValue)
                .font(.caption)
                .multilineTextAlignment(.center)
            
            Text("\(count)")
                .font(.headline)
                .foregroundColor(count > 0 ? .red : .secondary)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
                )
        )
        .onTapGesture {
            onTap()
        }
    }
}

// MARK: - Error Row View
struct ErrorRowView: View {
    let error: ErrorReport
    let onTap: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(error.localizedDescription)
                    .font(.subheadline)
                    .lineLimit(2)
                
                HStack {
                    Text(error.category.emoji)
                    Text(error.category.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(DateFormatter.shortTime.string(from: error.timestamp))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
    }
}

// MARK: - Error Detail View
struct ErrorDetailView: View {
    let error: ErrorReport
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // MARK: - Error Information
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Error Information")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(label: "Category", value: "\(error.category.emoji) \(error.category.rawValue)")
                            InfoRow(label: "Description", value: error.localizedDescription)
                            InfoRow(label: "Context", value: error.context.isEmpty ? "None" : error.context)
                            InfoRow(label: "Timestamp", value: DateFormatter.full.string(from: error.timestamp))
                        }
                    }
                    
                    // MARK: - Recovery Suggestions
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recovery Suggestions")
                            .font(.headline)
                        
                        let suggestions = ErrorManager.shared.getRecoverySuggestions(for: error.error)
                        
                        if suggestions.isEmpty {
                            Text("No specific recovery suggestions available")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(suggestions, id: \.self) { suggestion in
                                HStack(alignment: .top) {
                                    Image(systemName: "lightbulb.fill")
                                        .foregroundColor(.yellow)
                                        .font(.caption)
                                    
                                    Text(suggestion)
                                        .font(.subheadline)
                                    
                                    Spacer()
                                }
                            }
                        }
                    }
                    
                    // MARK: - Technical Details
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Technical Details")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(label: "Error Type", value: String(describing: type(of: error.error)))
                            InfoRow(label: "User Info", value: error.userInfo.isEmpty ? "None" : "\(error.userInfo.count) items")
                        }
                        
                        if !error.stackTrace.isEmpty {
                            Text("Stack Trace")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .padding(.top)
                            
                            ScrollView {
                                VStack(alignment: .leading, spacing: 2) {
                                    ForEach(Array(error.stackTrace.prefix(10).enumerated()), id: \.offset) { index, line in
                                        Text(line)
                                            .font(.system(.caption, design: .monospaced))
                                            .foregroundColor(.secondary)
                                    }
                                    
                                    if error.stackTrace.count > 10 {
                                        Text("... and \(error.stackTrace.count - 10) more")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .italic()
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                            .padding()
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(8)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Error Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Info Row
struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .frame(width: 100, alignment: .leading)
            
            Text(value)
                .font(.subheadline)
            
            Spacer()
        }
    }
}

// MARK: - Date Formatter Extensions
extension DateFormatter {
    static let shortTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()
    
    static let full: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        return formatter
    }()
}

// MARK: - Preview
#Preview {
    ErrorReportingView()
}
