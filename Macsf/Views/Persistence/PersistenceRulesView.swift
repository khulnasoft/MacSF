//
//  PersistenceRulesView.swift
//  Macsf
//
//  Enhanced persistence rules management inspired by BlockBlock
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct PersistenceRulesView: View {
    @StateObject private var persistenceManager = PersistenceManager.shared
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var searchText = ""
    @State private var selectedAction: PersistenceAction? = nil
    @State private var selectedType: PersistenceType? = nil
    @State private var selectedScope: RuleScope? = nil
    @State private var showingAddRule = false
    @State private var showingRuleDetails = false
    @State private var selectedRule: PersistenceRule?
    @State private var showingBulkActions = false
    @State private var selectedRules: Set<UUID> = []
    
    var filteredRules: [PersistenceRule] {
        persistenceManager.rules.filter { rule in
            // Search filter
            let matchesSearch = searchText.isEmpty || 
                rule.name.localizedCaseInsensitiveContains(searchText) ||
                rule.pattern.localizedCaseInsensitiveContains(searchText)
            
            // Action filter
            let matchesAction = selectedAction == nil || rule.action == selectedAction
            
            // Type filter
            let matchesType = selectedType == nil || rule.type == selectedType
            
            // Scope filter
            let matchesScope = selectedScope == nil || rule.scope == selectedScope
            
            return matchesSearch && matchesAction && matchesType && matchesScope
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Search and Filters
                searchAndFiltersSection
                
                // Rules List
                rulesListSection
            }
            .navigationTitle("Persistence Rules")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    EditButton()
                        .disabled(selectedRules.isEmpty)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button("Add Rule") {
                            showingAddRule = true
                        }
                        
                        Button("Import Rules") {
                            importRules()
                        }
                        
                        Button("Export Rules") {
                            exportRules()
                        }
                        
                        Divider()
                        
                        Button("Reset to Defaults") {
                            resetToDefaults()
                        }
                    } label: {
                        Image(systemName: "plus.circle")
                    }
                }
            }
            .sheet(isPresented: $showingAddRule) {
                AddPersistenceRuleView()
            }
            .sheet(isPresented: $showingRuleDetails) {
                if let rule = selectedRule {
                    PersistenceRuleDetailView(rule: rule)
                }
            }
            .alert("Delete Rules", isPresented: $showingBulkActions) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteSelectedRules()
                }
            } message: {
                Text("Are you sure you want to delete \(selectedRules.count) rule(s)?")
            }
        }
    }
    
    // MARK: - Search and Filters Section
    private var searchAndFiltersSection: some View {
        VStack(spacing: 16) {
            // Search Bar
            EnhancedSearchBar(
                searchText: $searchText,
                placeholder: "Search rules...",
                style: .prominent,
                showFilters: true
            )
            
            // Filter Chips
            filterChipsSection
        }
        .padding()
        .background(ThemeColors.shared(for: colorScheme).secondaryBG)
    }
    
    private var filterChipsSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                // Action Filter
                FilterChip(
                    title: "All Actions",
                    isSelected: selectedAction == nil,
                    action: { selectedAction = nil }
                )
                
                ForEach(PersistenceAction.allCases, id: \.self) { action in
                    FilterChip(
                        title: action.displayName,
                        isSelected: selectedAction == action,
                        action: { selectedAction = selectedAction == action ? nil : action }
                    )
                }
                
                Divider()
                    .frame(height: 20)
                
                // Type Filter
                FilterChip(
                    title: "All Types",
                    isSelected: selectedType == nil,
                    action: { selectedType = nil }
                )
                
                ForEach(PersistenceType.allCases, id: \.self) { type in
                    FilterChip(
                        title: type.displayName,
                        isSelected: selectedType == type,
                        action: { selectedType = selectedType == type ? nil : selectedType }
                    )
                }
                
                Divider()
                    .frame(height: 20)
                
                // Scope Filter
                FilterChip(
                    title: "All Scopes",
                    isSelected: selectedScope == nil,
                    action: { selectedScope = nil }
                )
                
                ForEach(RuleScope.allCases, id: \.self) { scope in
                    FilterChip(
                        title: scope.displayName,
                        isSelected: selectedScope == scope,
                        action: { selectedScope = selectedScope == scope ? nil : selectedScope }
                    )
                }
            }
            .padding(.horizontal)
        }
    }
    
    // MARK: - Rules List Section
    private var rulesListSection: some View {
        Group {
            if filteredRules.isEmpty {
                emptyStateView
            } else {
                rulesListView
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "shield.slash")
                .font(.system(size: 60))
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            
            VStack(spacing: 8) {
                Text("No Rules Found")
                    .font(.title2)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Text(searchText.isEmpty ? 
                     "No persistence rules configured" : 
                     "No rules match your search criteria")
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    .multilineTextAlignment(.center)
            }
            
            if searchText.isEmpty {
                Button("Add First Rule") {
                    showingAddRule = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    private var rulesListView: some View {
        List {
            ForEach(filteredRules) { rule in
                PersistenceRuleRow(
                    rule: rule,
                    isSelected: selectedRules.contains(rule.id),
                    onSelectionChange: { isSelected in
                        if isSelected {
                            selectedRules.insert(rule.id)
                        } else {
                            selectedRules.remove(rule.id)
                        }
                    },
                    onTap: {
                        selectedRule = rule
                        showingRuleDetails = true
                    },
                    onToggle: {
                        persistenceManager.toggleRule(rule)
                    },
                    onDelete: {
                        persistenceManager.removeRule(rule)
                    }
                )
            }
            .onDelete(perform: deleteRules)
        }
        .listStyle(PlainListStyle())
    }
    
    // MARK: - Helper Methods
    private func deleteRules(at offsets: IndexSet) {
        for offset in offsets {
            let rule = filteredRules[offset]
            persistenceManager.removeRule(rule)
        }
    }
    
    private func deleteSelectedRules() {
        for ruleId in selectedRules {
            if let rule = persistenceManager.rules.first(where: { $0.id == ruleId }) {
                persistenceManager.removeRule(rule)
            }
        }
        selectedRules.removeAll()
    }
    
    private func importRules() {
        // Import rules functionality
        LogInfo("Importing persistence rules", file: #file, function: #function, line: #line)
    }
    
    private func exportRules() {
        // Export rules functionality
        LogInfo("Exporting persistence rules", file: #file, function: #function, line: #line)
    }
    
    private func resetToDefaults() {
        // Reset to defaults functionality
        LogInfo("Resetting persistence rules to defaults", file: #file, function: #function, line: #line)
    }
}

// MARK: - Persistence Rule Row
struct PersistenceRuleRow: View {
    let rule: PersistenceRule
    let isSelected: Bool
    let onSelectionChange: (Bool) -> Void
    let onTap: () -> Void
    let onToggle: () -> Void
    let onDelete: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection Checkbox
            Button(action: {
                onSelectionChange(!isSelected)
            }) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundColor(isSelected ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).secondaryText)
            }
            .buttonStyle(.plain)
            
            // Rule Icon
            Image(systemName: rule.action.icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(rule.action.color)
                .frame(width: 24, height: 24)
            
            // Rule Info
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(rule.name)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundColor(rule.isEnabled ? ThemeColors.shared(for: colorScheme).primaryText : ThemeColors.shared(for: colorScheme).secondaryText)
                    
                    Spacer()
                    
                    // Rule Status Badge
                    HStack(spacing: 4) {
                        if !rule.isEnabled {
                            Badge(text: "Disabled", style: .warning)
                        }
                        
                        if rule.severity == .high || rule.severity == .critical {
                            Badge(text: rule.severity.displayName, style: .error)
                        }
                    }
                }
                
                HStack {
                    // Rule Details
                    Text(ruleDetails)
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    
                    Spacer()
                    
                    // Creation Date
                    Text(rule.creationDateFormatted)
                        .font(.caption2)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
            
            // Action Menu
            Menu {
                Button("Edit") {
                    onTap()
                }
                
                Button(rule.isEnabled ? "Disable" : "Enable") {
                    onToggle()
                }
                
                Divider()
                
                Button("Delete", role: .destructive) {
                    onDelete()
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .accessibilityLabel("Rule: \(rule.name)")
        .accessibilityHint("Double tap to edit, long press for options")
    }
    
    private var ruleDetails: String {
        var components: [String] = []
        
        components.append(rule.type.displayName)
        components.append(rule.action.displayName)
        
        if rule.scope != .all {
            components.append(rule.scope.displayName)
            components.append(rule.pattern)
        }
        
        return components.joined(separator: " • ")
    }
}

// MARK: - Add Persistence Rule View
struct AddPersistenceRuleView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var persistenceManager = PersistenceManager.shared
    
    @State private var ruleName = ""
    @State private var selectedAction: PersistenceAction = .alert
    @State private var selectedType: PersistenceType = .launchd
    @State private var selectedScope: RuleScope = .path
    @State private var pattern = ""
    @State private var description = ""
    @State private var selectedSeverity: RuleSeverity = .medium
    
    var isFormValid: Bool {
        !ruleName.isEmpty && !pattern.isEmpty
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Basic Information") {
                    TextField("Rule Name", text: $ruleName)
                    
                    Picker("Action", selection: $selectedAction) {
                        ForEach(PersistenceAction.allCases, id: \.self) { action in
                            Label(action.displayName, systemImage: action.icon)
                                .tag(action)
                        }
                    }
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(PersistenceType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                    
                    Picker("Severity", selection: $selectedSeverity) {
                        ForEach(RuleSeverity.allCases, id: \.self) { severity in
                            Text(severity.displayName).tag(severity)
                        }
                    }
                }
                
                Section("Rule Scope") {
                    Picker("Scope", selection: $selectedScope) {
                        ForEach(RuleScope.allCases, id: \.self) { scope in
                            Text(scope.displayName).tag(scope)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if selectedScope != .all {
                        TextField("Pattern", text: $pattern)
                            .textContentType(.URL)
                        
                        Text(patternHelpText)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Description") {
                    TextField("Optional description", text: $description, axis: .vertical)
                        .lineLimit(3)
                }
            }
            .navigationTitle("Add Persistence Rule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addRule()
                    }
                    .disabled(!isFormValid)
                }
            }
        }
    }
    
    private var patternHelpText: String {
        switch selectedScope {
        case .path:
            return "Use * for wildcards (e.g., /Library/LaunchDaemons/*)"
        case .process:
            return "Use * for wildcards (e.g., suspicious*)"
        case .codeSigning:
            return "Values: signed, unsigned, apple, developer, adhoc"
        case .user:
            return "Enter username (e.g., root, admin)"
        case .all:
            return ""
        }
    }
    
    private func addRule() {
        let rule = PersistenceRule(
            name: ruleName,
            action: selectedAction,
            type: selectedType,
            scope: selectedScope,
            pattern: pattern,
            description: description.isEmpty ? nil : description,
            severity: selectedSeverity
        )
        
        persistenceManager.addRule(rule)
        dismiss()
    }
}

#Preview {
    PersistenceRulesView()
}
