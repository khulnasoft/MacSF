//
//  EnhancedToolbar.swift
//  Macsf
//
//  Enhanced toolbar with improved UX and accessibility
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Toolbar Styles
enum ToolbarStyle {
    case standard
    case compact
    case prominent
    case minimal
}

// MARK: - Enhanced Toolbar
struct EnhancedToolbar: View {
    let style: ToolbarStyle
    let title: String?
    let leadingItems: [ToolbarItem]
    let centerItems: [ToolbarItem]
    let trailingItems: [ToolbarItem]
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    struct ToolbarItem: Identifiable {
        let id = UUID()
        let title: String
        let systemImage: String?
        let badge: Int?
        let action: () -> Void
        let isEnabled: Bool
        let isVisible: Bool
        
        init(
            title: String,
            systemImage: String? = nil,
            badge: Int? = nil,
            isEnabled: Bool = true,
            isVisible: Bool = true,
            action: @escaping () -> Void
        ) {
            self.title = title
            self.systemImage = systemImage
            self.badge = badge
            self.isEnabled = isEnabled
            self.isVisible = isVisible
            self.action = action
        }
    }
    
    var body: some View {
        HStack(spacing: style.spacing) {
            // Leading Items
            leadingItemsView
            
            Spacer()
            
            // Center Items (Title)
            centerItemsView
            
            Spacer()
            
            // Trailing Items
            trailingItemsView
        }
        .padding(style.padding)
        .background(backgroundView)
        .overlay(borderView)
    }
    
    private var leadingItemsView: some View {
        HStack(spacing: 8) {
            ForEach(visibleItems(leadingItems)) { item in
                toolbarItem(item)
            }
        }
    }
    
    private var centerItemsView: some View {
        Group {
            if let title = title {
                Text(title)
                    .font(style.titleFont)
                    .fontWeight(style.titleWeight)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            } else {
                HStack(spacing: 8) {
                    ForEach(visibleItems(centerItems)) { item in
                        toolbarItem(item)
                    }
                }
            }
        }
    }
    
    private var trailingItemsView: some View {
        HStack(spacing: 8) {
            ForEach(visibleItems(trailingItems)) { item in
                toolbarItem(item)
            }
        }
    }
    
    private func toolbarItem(_ item: ToolbarItem) -> some View {
        Button(action: item.action) {
            HStack(spacing: 4) {
                if let systemImage = item.systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: style.iconSize, weight: .medium))
                        .foregroundColor(itemColor(for: item))
                }
                
                if style == .prominent || style == .standard {
                    Text(item.title)
                        .font(style.labelFont)
                        .foregroundColor(itemColor(for: item))
                }
                
                if let badge = item.badge, badge > 0 {
                    Badge(text: "\(badge)", style: .update)
                }
            }
            .padding(style.itemPadding)
            .background(
                RoundedRectangle(cornerRadius: style.itemCornerRadius)
                    .fill(itemBackground(for: item))
            )
        }
        .buttonStyle(.plain)
        .disabled(!item.isEnabled)
        .opacity(item.isEnabled ? 1.0 : 0.5)
        .accessibilityLabel(item.title)
        .accessibilityHint(item.isEnabled ? "Double tap to activate" : "Disabled")
        .scaleEffect(item.isEnabled ? 1.0 : 0.95)
        .animation(.easeInOut(duration: animationEnabled ? 0.2 : 0), value: item.isEnabled)
    }
    
    private func visibleItems(_ items: [ToolbarItem]) -> [ToolbarItem] {
        items.filter { $0.isVisible }
    }
    
    private func itemColor(for item: ToolbarItem) -> Color {
        if item.isEnabled {
            return ThemeColors.shared(for: colorScheme).primaryText
        } else {
            return ThemeColors.shared(for: colorScheme).secondaryText
        }
    }
    
    private func itemBackground(for item: ToolbarItem) -> Color {
        switch style {
        case .prominent:
            return item.isEnabled ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).tertiaryBG
        case .standard:
            return ThemeColors.shared(for: colorScheme).secondaryBG
        case .compact, .minimal:
            return Color.clear
        }
    }
    
    private var backgroundView: some View {
        Group {
            switch style {
            case .standard, .prominent:
                ThemeColors.shared(for: colorScheme).secondaryBG
            case .compact, .minimal:
                ThemeColors.shared(for: colorScheme).primaryBG
            }
        }
    }
    
    private var borderView: some View {
        Group {
            if style == .standard || style == .prominent {
                Rectangle()
                    .fill(ThemeColors.shared(for: colorScheme).border)
                    .frame(height: 1)
            } else {
                EmptyView()
            }
        }
    }
}

// MARK: - Toolbar Style Extensions
extension ToolbarStyle {
    var padding: EdgeInsets {
        switch self {
        case .standard, .prominent:
            return EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        case .compact:
            return EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        case .minimal:
            return EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8)
        }
    }
    
    var spacing: CGFloat {
        switch self {
        case .standard, .prominent:
            return 12
        case .compact:
            return 8
        case .minimal:
            return 4
        }
    }
    
    var titleFont: Font {
        switch self {
        case .standard, .prominent:
            return .title2
        case .compact:
            return .headline
        case .minimal:
            return .subheadline
        }
    }
    
    var titleWeight: Font.Weight {
        switch self {
        case .standard, .prominent:
            return .semibold
        case .compact, .minimal:
            return .medium
        }
    }
    
    var labelFont: Font {
        switch self {
        case .standard, .prominent:
            return .subheadline
        case .compact:
            return .caption
        case .minimal:
            return .caption2
        }
    }
    
    var iconSize: CGFloat {
        switch self {
        case .standard, .prominent:
            return 16
        case .compact:
            return 14
        case .minimal:
            return 12
        }
    }
    
    var itemPadding: EdgeInsets {
        switch self {
        case .standard, .prominent:
            return EdgeInsets(top: 6, leading: 10, bottom: 6, trailing: 10)
        case .compact:
            return EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8)
        case .minimal:
            return EdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 6)
        }
    }
    
    var itemCornerRadius: CGFloat {
        switch self {
        case .standard, .prominent:
            return 6
        case .compact:
            return 4
        case .minimal:
            return 2
        }
    }
}

// MARK: - Enhanced Search Toolbar
struct SearchToolbar: View {
    @Binding var searchText: String
    let placeholder: String
    let onSearchChanged: ((String) -> Void)?
    let onSearchSubmitted: ((String) -> Void)?
    let showFilters: Bool
    let onFilterTap: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    @State private var isSearchFocused = false
    
    var body: some View {
        HStack(spacing: 12) {
            // Search Field
            EnhancedSearchBar(
                searchText: $searchText,
                placeholder: placeholder,
                style: .minimal,
                onSearchChanged: onSearchChanged,
                onSearchSubmitted: onSearchSubmitted,
                showFilters: showFilters,
                onFilterTap: onFilterTap
            )
            
            // Quick Actions
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(ThemeColors.shared(for: colorScheme).secondaryBG)
    }
}

// MARK: - Status Toolbar
struct StatusToolbar: View {
    let statusText: String
    let progress: Double?
    let showProgress: Bool
    let actionItems: [EnhancedToolbar.ToolbarItem]
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        HStack(spacing: 16) {
            // Status Text
            HStack(spacing: 8) {
                if showProgress {
                    ProgressView()
                        .scaleEffect(0.8)
                }
                
                Text(statusText)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            Spacer()
            
            // Action Items
            HStack(spacing: 8) {
                ForEach(actionItems) { item in
                    toolbarButtonItem(item)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(ThemeColors.shared(for: colorScheme).secondaryBG)
    }
    
    private func toolbarButtonItem(_ item: EnhancedToolbar.ToolbarItem) -> some View {
        Button(action: item.action) {
            HStack(spacing: 4) {
                if let systemImage = item.systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                }
                
                Text(item.title)
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            }
        }
        .buttonStyle(.plain)
        .disabled(!item.isEnabled)
        .opacity(item.isEnabled ? 1.0 : 0.5)
        .accessibilityLabel(item.title)
    }
}

// MARK: - Contextual Toolbar
struct ContextualToolbar: View {
    let title: String
    let subtitle: String?
    let primaryAction: EnhancedToolbar.ToolbarItem?
    let secondaryActions: [Enhanced.ToolbarItem]
    let isVisible: Bool
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Main Content
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    }
                }
                
                Spacer()
                
                // Primary Action
                if let primaryAction = primaryAction {
                    Button(action: primaryAction.action) {
                        HStack(spacing: 6) {
                            if let systemImage = primaryAction.systemImage {
                                Image(systemName: systemImage)
                                    .font(.system(size: 14, weight: .medium))
                            }
                            
                            Text(primaryAction.title)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(ThemeColors.shared(for: colorScheme).accent)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!primaryAction.isEnabled)
                }
                
                // Secondary Actions
                HStack(spacing: 8) {
                    ForEach(secondaryActions) { item in
                        Button(action: item.action) {
                            Image(systemName: item.systemImage ?? "circle")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                        }
                        .buttonStyle(.plain)
                        .disabled(!item.isEnabled)
                        .accessibilityLabel(item.title)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            
            // Divider
            Rectangle()
                .fill(ThemeColors.shared(for: colorScheme).border)
                .frame(height: 1)
        }
        .background(ThemeColors.shared(for: colorScheme).secondaryBG)
        .offset(y: isVisible ? 0 : -100)
        .opacity(isVisible ? 1.0 : 0.0)
        .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: isVisible)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        EnhancedToolbar(
            style: .standard,
            title: "Applications",
            leadingItems: [
                .init(title: "Back", systemImage: "chevron.left") { },
                .init(title: "Menu", systemImage: "line.3.horizontal") { }
            ],
            centerItems: [],
            trailingItems: [
                .init(title: "Search", systemImage: "magnifyingglass") { },
                .init(title: "Settings", systemImage: "gear") { }
            ]
        )
        
        SearchToolbar(
            searchText: .constant(""),
            placeholder: "Search applications...",
            showFilters: true
        )
        
        StatusToolbar(
            statusText: "Loading applications...",
            progress: 0.7,
            showProgress: true,
            actionItems: [
                .init(title: "Cancel", systemImage: "xmark") { }
            ]
        )
    }
    .padding()
}
