//
//  FirewallRulesView.swift
//  Macsf
//
//  Enhanced firewall rules management with modern UI/UX
//  Created by Security Enhancement on 1/28/26.
//

import SwiftUI

struct FirewallRulesView: View {
    @StateObject private var firewallManager = FirewallManager.shared
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    @State private var searchText = ""
    @State private var selectedAction: FirewallAction? = nil
    @State private var selectedScope: FirewallScope? = nil
    @State private var selectedType: RuleType? = nil
    @State private var showingAddRule = false
    @State private var showingRuleDetails = false
    @State private var selectedRule: FirewallRule?
    @State private var showingBulkActions = false
    @State private var selectedRules: Set<UUID> = []
    
    var filteredRules: [FirewallRule] {
        firewallManager.rules.filter { rule in
            // Search filter
            let matchesSearch = searchText.isEmpty || 
                rule.name.localizedCaseInsensitiveContains(searchText) ||
                rule.path?.localizedCaseInsensitiveContains(searchText) == true ||
                rule.endpointAddr?.localizedCaseInsensitiveContains(searchText) == true
            
            // Action filter
            let matchesAction = selectedAction == nil || rule.action == selectedAction
            
            // Scope filter
            let matchesScope = selectedScope == nil || rule.scope == selectedScope
            
            // Type filter
            let matchesType = selectedType == nil || rule.type == selectedType
            
            return matchesSearch && matchesAction && matchesScope && matchesType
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
            .navigationTitle("Firewall Rules")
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
                AddFirewallRuleView()
            }
            .sheet(isPresented: $showingRuleDetails) {
                if let rule = selectedRule {
                    FirewallRuleDetailView(rule: rule)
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
                
                ForEach(FirewallAction.allCases, id: \.self) { action in
                    FilterChip(
                        title: action.displayName,
                        isSelected: selectedAction == action,
                        action: { selectedAction = selectedAction == action ? nil : action }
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
                
                ForEach(FirewallScope.allCases, id: \.self) { scope in
                    FilterChip(
                        title: scope.displayName,
                        isSelected: selectedScope == scope,
                        action: { selectedScope = selectedScope == scope ? nil : scope }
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
                
                ForEach(RuleType.allCases, id: \.self) { type in
                    FilterChip(
                        title: type.displayName,
                        isSelected: selectedType == type,
                        action: { selectedType = selectedType == type ? nil : type }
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
                     "No firewall rules configured" : 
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
                FirewallRuleRow(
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
                        firewallManager.toggleRule(rule)
                    },
                    onDelete: {
                        firewallManager.removeRule(rule)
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
            firewallManager.removeRule(rule)
        }
    }
    
    private func deleteSelectedRules() {
        for ruleId in selectedRules {
            if let rule = firewallManager.rules.first(where: { $0.id == ruleId }) {
                firewallManager.removeRule(rule)
            }
        }
        selectedRules.removeAll()
    }
    
    private func importRules() {
        // Import rules functionality
        LogInfo("Importing firewall rules", file: #file, function: #function, line: #line)
    }
    
    private func exportRules() {
        // Export rules functionality
        LogInfo("Exporting firewall rules", file: #file, function: #function, line: #line)
    }
    
    private func resetToDefaults() {
        // Reset to defaults functionality
        LogInfo("Resetting firewall rules to defaults", file: #file, function: #function, line: #line)
    }
}

// MARK: - Firewall Rule Row
struct FirewallRuleRow: View {
    let rule: FirewallRule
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
                        .foregroundColor(rule.isDisabled ? ThemeColors.shared(for: colorScheme).secondaryText : ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Spacer()
                    
                    // Rule Status Badge
                    HStack(spacing: 4) {
                        if rule.isDisabled {
                            Badge(text: "Disabled", style: .warning)
                        } else if rule.isTemporary {
                            Badge(text: "Temporary", style: .update)
                        }
                        
                        if rule.isExpired {
                            Badge(text: "Expired", style: .warning)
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
                    Text(rule.creationDate, style: .relative)
                        .font(.caption2)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
            
            // Action Menu
            Menu {
                Button("Edit") {
                    onTap()
                }
                
                Button(rule.isDisabled ? "Enable" : "Disable") {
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
        
        components.append(rule.scope.displayName)
        components.append(rule.protocol.displayName)
        
        if let path = rule.path {
            components.append(path.components(separatedBy: "/").last ?? path)
        }
        
        if let endpoint = rule.endpointAddr {
            components.append(endpoint)
        }
        
        return components.joined(separator: " • ")
    }
}

// MARK: - Filter Chip
struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .medium : .regular)
                .foregroundColor(isSelected ? .white : ThemeColors.shared(for: colorScheme).primaryText)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isSelected ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).secondaryBG)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Add Firewall Rule View
struct AddFirewallRuleView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var firewallManager = FirewallManager.shared
    
    @State private var ruleName = ""
    @State private var selectedAction: FirewallAction = .allow
    @State private var selectedScope: FirewallScope = .process
    @State private var selectedProtocol: FirewallProtocol = .any
    @State private var selectedType: RuleType = .user
    @State private var processPath = ""
    @State private var endpointAddr = ""
    @State private var endpointHost = ""
    @State private var endpointPort = ""
    @State private var isEndpointAddrRegex = false
    @State private var expirationEnabled = false
    @State private var expirationDate = Date().addingTimeInterval(86400) // 24 hours from now
    
    var isFormValid: Bool {
        !ruleName.isEmpty && 
        ((selectedScope == .process && !processPath.isEmpty) ||
         (selectedScope == .endpoint && !endpointAddr.isEmpty))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Basic Information") {
                    TextField("Rule Name", text: $ruleName)
                    
                    Picker("Action", selection: $selectedAction) {
                        ForEach(FirewallAction.allCases, id: \.self) { action in
                            Label(action.displayName, systemImage: action.icon)
                                .tag(action)
                        }
                    }
                    
                    Picker("Type", selection: $selectedType) {
                        ForEach(RuleType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                }
                
                Section("Rule Scope") {
                    Picker("Scope", selection: $selectedScope) {
                        ForEach(FirewallScope.allCases, id: \.self) { scope in
                            Text(scope.displayName).tag(scope)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    switch selectedScope {
                    case .process:
                        TextField("Process Path", text: $processPath)
                            .textContentType(.URL)
                        
                    case .endpoint:
                        TextField("Endpoint Address", text: $endpointAddr)
                            .textContentType(.URL)
                        
                        TextField("Endpoint Host", text: $endpointHost)
                            .textContentType(.URL)
                        
                        TextField("Port", text: $endpointPort)
                        
                        Toggle("Use Regex for Address", isOn: $isEndpointAddrRegex)
                        
                    case .global:
                        Text("Global rules apply to all connections")
                            .foregroundColor(.secondary)
                    }
                }
                
                Section("Protocol") {
                    Picker("Protocol", selection: $selectedProtocol) {
                        ForEach(FirewallProtocol.allCases, id: \.self) { protocol in
                            Text(protocol.displayName).tag(protocol)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                if selectedType == .temporary {
                    Section("Expiration") {
                        Toggle("Set Expiration", isOn: $expirationEnabled)
                        
                        if expirationEnabled {
                            DatePicker("Expiration Date", selection: $expirationDate, displayedComponents: [.date, .hourAndMinute])
                        }
                    }
                }
            }
            .navigationTitle("Add Firewall Rule")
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
    
    private func addRule() {
        var rule = FirewallRule(
            name: ruleName,
            action: selectedAction,
            scope: selectedScope,
            protocol: selectedProtocol,
            type: selectedType,
            path: selectedScope == .process ? processPath : nil,
            endpointAddr: selectedScope == .endpoint ? endpointAddr : nil,
            endpointHost: selectedScope == .endpoint ? endpointHost : nil,
            endpointPort: selectedScope == .endpoint ? endpointPort : nil
        )
        
        rule.isEndpointAddrRegex = isEndpointAddrRegex
        
        if expirationEnabled {
            rule.expirationDate = expirationDate
        }
        
        firewallManager.addRule(rule)
        dismiss()
    }
}

#Preview {
    FirewallRulesView()
}
