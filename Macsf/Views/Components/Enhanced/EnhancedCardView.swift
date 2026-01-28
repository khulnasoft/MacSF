//
//  EnhancedCardView.swift
//  Macsf
//
//  Enhanced card component with improved UX and accessibility
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Card Styles
enum CardStyle {
    case standard
    case elevated
    case outlined
    case glass
    case compact
}

// MARK: - Enhanced Card View
struct EnhancedCardView<Content: View>: View {
    let style: CardStyle
    let content: () -> Content
    let onTap: (() -> Void)?
    let onLongPress: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    @State private var isHovered = false
    @State private var isPressed = false
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    init(
        style: CardStyle = .standard,
        onTap: (() -> Void)? = nil,
        onLongPress: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.style = style
        self.onTap = onTap
        self.onLongPress = onLongPress
        self.content = content
    }
    
    var body: some View {
        Group {
            if let onTap = onTap {
                Button(action: onTap) {
                    cardContent
                }
                .buttonStyle(CardButtonStyle(isPressed: $isPressed))
                .onLongPressGesture(minimumDuration: 0.5, maximumDistance: 10) {
                    onLongPress?()
                }
            } else {
                cardContent
            }
        }
        .accessibilityElement(children: .combine)
        .scaleEffect(isPressed ? 0.98 : 1.0)
        .animation(.easeInOut(duration: 0.1), value: isPressed)
    }
    
    private var cardContent: some View {
        content()
            .padding(style.padding)
            .background(backgroundView)
            .overlay(borderView)
            .shadow(color: shadowColor, radius: shadowRadius, x: 0, y: shadowOffset)
            .scaleEffect(isHovered && onTap != nil ? 1.02 : 1.0)
            .animation(.easeInOut(duration: animationEnabled ? 0.2 : 0), value: isHovered)
            .onHover { hovering in
                isHovered = hovering
            }
    }
    
    private var backgroundView: some View {
        Group {
            switch style {
            case .standard:
                ThemeColors.shared(for: colorScheme).secondaryBG
            case .elevated:
                ThemeColors.shared(for: colorScheme).secondaryBG
            case .outlined:
                ThemeColors.shared(for: colorScheme).primaryBG
            case .glass:
                ThemeColors.shared(for: colorScheme).glassBackground
            case .compact:
                ThemeColors.shared(for: colorScheme).secondaryBG
            }
        }
        .cornerRadius(style.cornerRadius)
    }
    
    private var borderView: some View {
        Group {
            switch style {
            case .standard, .elevated, .compact:
                EmptyView()
            case .outlined:
                RoundedRectangle(cornerRadius: style.cornerRadius)
                    .stroke(ThemeColors.shared(for: colorScheme).border.opacity(0.3), lineWidth: 1)
            case .glass:
                RoundedRectangle(cornerRadius: style.cornerRadius)
                    .stroke(ThemeColors.shared(for: colorScheme).border.opacity(0.2), lineWidth: 1)
            }
        }
    }
    
    private var shadowColor: Color {
        switch style {
        case .standard, .outlined, .compact:
            return .clear
        case .elevated:
            return ThemeColors.shared(for: colorScheme).shadow.opacity(0.2)
        case .glass:
            return ThemeColors.shared(for: colorScheme).shadow.opacity(0.1)
        }
    }
    
    private var shadowRadius: CGFloat {
        switch style {
        case .standard, .outlined, .compact:
            return 0
        case .elevated:
            return 8
        case .glass:
            return 4
        }
    }
    
    private var shadowOffset: CGFloat {
        switch style {
        case .standard, .outlined, .compact:
            return 0
        case .elevated:
            return 2
        case .glass:
            return 1
        }
    }
}

// MARK: - Card Button Style
struct CardButtonStyle: ButtonStyle {
    @Binding var isPressed: Bool
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .onAppear {
                isPressed = configuration.isPressed
            }
            .onChange(of: configuration.isPressed) { newValue in
                isPressed = newValue
            }
    }
}

// MARK: - Card Style Extensions
extension CardStyle {
    var padding: EdgeInsets {
        switch self {
        case .standard, .elevated, .glass:
            return EdgeInsets(top: 16, leading: 16, bottom: 16, trailing: 16)
        case .outlined:
            return EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12)
        case .compact:
            return EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8)
        }
    }
    
    var cornerRadius: CGFloat {
        switch self {
        case .standard, .elevated, .glass:
            return 12
        case .outlined:
            return 8
        case .compact:
            return 6
        }
    }
}

// MARK: - Enhanced App Card
struct EnhancedAppCard: View {
    let appInfo: AppInfo
    let isGridMode: Bool
    let onTap: () -> Void
    let onSecondaryAction: (() -> Void)?
    
    @EnvironmentObject var appState: AppState
    @Environment(\.colorScheme) var colorScheme
    @State private var isHovered = false
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    init(
        appInfo: AppInfo,
        isGridMode: Bool = false,
        onTap: @escaping () -> Void,
        onSecondaryAction: (() -> Void)? = nil
    ) {
        self.appInfo = appInfo
        self.isGridMode = isGridMode
        self.onTap = onTap
        self.onSecondaryAction = onSecondaryAction
    }
    
    var body: some View {
        EnhancedCardView(
            style: isGridMode ? .elevated : .outlined,
            onTap: onTap,
            onLongPress: onSecondaryAction
        ) {
            cardContent
        }
        .accessibilityLabel("\(appInfo.appName) application")
        .accessibilityHint("Double-click to view details, long press for options")
    }
    
    private var cardContent: some View {
        Group {
            if isGridMode {
                gridContent
            } else {
                listContent
            }
        }
    }
    
    private var gridContent: some View {
        VStack(spacing: 12) {
            // App Icon
            appIcon
            
            // App Name
            Text(appInfo.appName)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                .lineLimit(2)
                .multilineTextAlignment(.center)
            
            // App Details
            appDetails
        }
        .frame(maxWidth: 120)
    }
    
    private var listContent: some View {
        HStack(spacing: 12) {
            // App Icon
            appIcon
            
            // App Info
            VStack(alignment: .leading, spacing: 4) {
                Text(appInfo.appName)
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                appDetails
            }
            
            Spacer()
            
            // Secondary Action Button
            if let onSecondaryAction = onSecondaryAction {
                Button(action: onSecondaryAction) {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("More options")
            }
        }
    }
    
    private var appIcon: some View {
        Group {
            if let icon = appInfo.appIcon {
                Image(nsImage: icon)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(ThemeColors.shared(for: colorScheme).tertiaryBG)
                    .overlay(
                        Image(systemName: "app.fill")
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    )
            }
        }
        .frame(width: isGridMode ? 48 : 32, height: isGridMode ? 48 : 32)
        .cornerRadius(8)
    }
    
    private var appDetails: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Version
            if !appInfo.appVersion.isEmpty {
                Text("Version \(appInfo.appVersion)")
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            // Size
            if appInfo.bundleSize > 0 {
                Text(ByteCountFormatter.string(fromByteCount: appInfo.bundleSize, countStyle: .file))
                    .font(.caption)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            // Badges
            HStack(spacing: 4) {
                if appInfo.system {
                    Badge(text: "System", style: .system)
                }
                if appInfo.webApp {
                    Badge(text: "Web", style: .web)
                }
                if appInfo.steam {
                    Badge(text: "Steam", style: .steam)
                }
            }
        }
    }
}

// MARK: - Badge Component
struct Badge: View {
    let text: String
    let style: BadgeStyle
    
    @Environment(\.colorScheme) var colorScheme
    
    enum BadgeStyle {
        case system
        case web
        case steam
        case update
        case warning
        
        var color: Color {
            switch self {
            case .system:
                return .orange
            case .web:
                return .blue
            case .steam:
                return .purple
            case .update:
                return .green
            case .warning:
                return .red
            }
        }
    }
    
    var body: some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(style.color.opacity(0.2))
            .foregroundColor(style.color)
            .cornerRadius(4)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        EnhancedCardView(style: .standard) {
            Text("Standard Card")
                .foregroundColor(.primary)
        }
        
        EnhancedCardView(style: .elevated, onTap: {}) {
            Text("Elevated Card")
                .foregroundColor(.primary)
        }
        
        EnhancedCardView(style: .outlined) {
            Text("Outlined Card")
                .foregroundColor(.primary)
        }
        
        EnhancedCardView(style: .glass) {
            Text("Glass Card")
                .foregroundColor(.primary)
        }
    }
    .padding()
}
