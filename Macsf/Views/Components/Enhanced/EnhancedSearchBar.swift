//
//  EnhancedSearchBar.swift
//  Macsf
//
//  Enhanced search bar with improved UX and accessibility
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Search Bar Styles
enum SearchBarStyle {
    case standard
    case prominent
    case minimal
    case compact
}

// MARK: - Enhanced Search Bar
struct EnhancedSearchBar: View {
    @Binding var searchText: String
    let placeholder: String
    let style: SearchBarStyle
    let onSearchChanged: ((String) -> Void)?
    let onSearchSubmitted: ((String) -> Void)?
    let showFilters: Bool
    let onFilterTap: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    @State private var isFocused = false
    @State private var showingFilters = false
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    @FocusState private var searchFieldFocused: Bool
    
    init(
        searchText: Binding<String>,
        placeholder: String = "Search...",
        style: SearchBarStyle = .standard,
        onSearchChanged: ((String) -> Void)? = nil,
        onSearchSubmitted: ((String) -> Void)? = nil,
        showFilters: Bool = false,
        onFilterTap: (() -> Void)? = nil
    ) {
        self._searchText = searchText
        self.placeholder = placeholder
        self.style = style
        self.onSearchChanged = onSearchChanged
        self.onSearchSubmitted = onSearchSubmitted
        self.showFilters = showFilters
        self.onFilterTap = onFilterTap
    }
    
    var body: some View {
        HStack(spacing: style.spacing) {
            // Search Icon
            searchIcon
            
            // Search Field
            searchField
            
            // Clear Button
            if !searchText.isEmpty {
                clearButton
            }
            
            // Filter Button
            if showFilters {
                filterButton
            }
        }
        .padding(style.padding)
        .background(backgroundView)
        .overlay(borderView)
        .cornerRadius(style.cornerRadius)
        .scaleEffect(isFocused ? 1.02 : 1.0)
        .animation(.easeInOut(duration: animationEnabled ? 0.2 : 0), value: isFocused)
        .onTapGesture {
            searchFieldFocused = true
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Search")
        .accessibilityHint("Type to search applications")
    }
    
    private var searchIcon: some View {
        Image(systemName: "magnifyingglass")
            .foregroundColor(iconColor)
            .font(.system(size: style.iconSize, weight: .medium))
    }
    
    private var searchField: some View {
        TextField(placeholder, text: $searchText)
            .focused($searchFieldFocused)
            .textFieldStyle(PlainTextFieldStyle())
            .font(.system(size: style.fontSize))
            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            .onSubmit {
                onSearchSubmitted?(searchText)
            }
            .onChange(of: searchText) { newValue in
                onSearchChanged?(newValue)
            }
            .onChange(of: searchFieldFocused) { newValue in
                isFocused = newValue
            }
    }
    
    private var clearButton: some View {
        Button(action: {
            searchText = ""
            searchFieldFocused = true
        }) {
            Image(systemName: "xmark.circle.fill")
                .foregroundColor(iconColor)
                .font(.system(size: style.iconSize))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Clear search")
        .transition(.scale.combined(with: .opacity))
    }
    
    private var filterButton: some View {
        Button(action: {
            onFilterTap?()
            showingFilters.toggle()
        }) {
            Image(systemName: showingFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                .foregroundColor(showingFilters ? ThemeColors.shared(for: colorScheme).accent : iconColor)
                .font(.system(size: style.iconSize))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search filters")
        .accessibilityValue(showingFilters ? "Filters applied" : "No filters")
    }
    
    private var backgroundView: some View {
        ThemeColors.shared(for: colorScheme).secondaryBG
    }
    
    private var borderView: some View {
        RoundedRectangle(cornerRadius: style.cornerRadius)
            .stroke(
                isFocused ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).border,
                lineWidth: isFocused ? 2 : 1
            )
    }
    
    private var iconColor: Color {
        isFocused ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).secondaryText
    }
}

// MARK: - Search Suggestions View
struct SearchSuggestionsView: View {
    let suggestions: [String]
    let searchText: String
    let onSuggestionSelected: (String) -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    var body: some View {
        if !suggestions.isEmpty {
            VStack(spacing: 0) {
                ForEach(filteredSuggestions, id: \.self) { suggestion in
                    suggestionRow(suggestion)
                }
            }
            .background(ThemeColors.shared(for: colorScheme).primaryBG)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(ThemeColors.shared(for: colorScheme).border, lineWidth: 1)
            )
            .cornerRadius(8)
            .shadow(color: ThemeColors.shared(for: colorScheme).shadow.opacity(0.2), radius: 4, x: 0, y: 2)
            .transition(.opacity.combined(with: .move(edge: .top)))
            .animation(.easeInOut(duration: animationEnabled ? 0.2 : 0), value: suggestions)
        }
    }
    
    private var filteredSuggestions: [String] {
        if searchText.isEmpty {
            return Array(suggestions.prefix(5))
        } else {
            return suggestions.filter { $0.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    private func suggestionRow(_ suggestion: String) -> some View {
        Button(action: {
            onSuggestionSelected(suggestion)
        }) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    .font(.caption)
                
                Text(suggestion)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    .font(.subheadline)
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(ThemeColors.shared(for: colorScheme).primaryBG)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Suggestion: \(suggestion)")
    }
}

// MARK: - Recent Searches View
struct RecentSearchesView: View {
    let recentSearches: [String]
    let onRecentSelected: (String) -> Void
    let onClearRecent: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        if !recentSearches.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Recent Searches")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    
                    Spacer()
                    
                    Button("Clear") {
                        onClearRecent()
                    }
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                }
                
                VStack(spacing: 4) {
                    ForEach(recentSearches, id: \.self) { search in
                        recentSearchRow(search)
                    }
                }
            }
            .padding(12)
            .background(ThemeColors.shared(for: colorScheme).secondaryBG)
            .cornerRadius(8)
        }
    }
    
    private func recentSearchRow(_ search: String) -> some View {
        Button(action: {
            onRecentSelected(search)
        }) {
            HStack {
                Image(systemName: "clock")
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    .font(.caption)
                
                Text(search)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    .font(.subheadline)
                
                Spacer()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Recent search: \(search)")
    }
}

// MARK: - Search Bar Style Extensions
extension SearchBarStyle {
    var padding: EdgeInsets {
        switch self {
        case .standard:
            return EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        case .prominent:
            return EdgeInsets(top: 16, leading: 20, bottom: 16, trailing: 20)
        case .minimal:
            return EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        case .compact:
            return EdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10)
        }
    }
    
    var cornerRadius: CGFloat {
        switch self {
        case .standard, .prominent:
            return 10
        case .minimal:
            return 6
        case .compact:
            return 4
        }
    }
    
    var spacing: CGFloat {
        switch self {
        case .standard, .prominent:
            return 12
        case .minimal:
            return 8
        case .compact:
            return 6
        }
    }
    
    var fontSize: CGFloat {
        switch self {
        case .standard, .prominent:
            return 16
        case .minimal:
            return 14
        case .compact:
            return 12
        }
    }
    
    var iconSize: CGFloat {
        switch self {
        case .standard, .prominent:
            return 16
        case .minimal:
            return 14
        case .compact:
            return 12
        }
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        EnhancedSearchBar(
            searchText: .constant(""),
            placeholder: "Search applications...",
            style: .standard,
            showFilters: true
        )
        
        EnhancedSearchBar(
            searchText: .constant("Test"),
            placeholder: "Search...",
            style: .prominent
        )
        
        EnhancedSearchBar(
            searchText: .constant(""),
            placeholder: "Quick search",
            style: .minimal
        )
    }
    .padding()
}
