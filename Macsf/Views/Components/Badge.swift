//
//  Badge.swift
//  Macsf
//
//  Badge component for displaying status indicators
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Badge Component
struct Badge: View {
    let text: String
    let style: BadgeStyle
    let size: BadgeSize
    let icon: String?
    
    @Environment(\.colorScheme) var colorScheme
    
    init(
        text: String,
        style: BadgeStyle = .primary,
        size: BadgeSize = .medium,
        icon: String? = nil
    ) {
        self.text = text
        self.style = style
        self.size = size
        self.icon = icon
    }
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(iconFont)
            }
            
            Text(text)
                .font(textFont)
                .fontWeight(.medium)
        }
        .foregroundColor(foregroundColor)
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .background(
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(backgroundColor)
        )
    }
    
    // MARK: - Computed Properties
    private var iconFont: Font {
        switch size {
        case .small: return .caption2
        case .medium: return .caption
        case .large: return .subheadline
        }
    }
    
    private var textFont: Font {
        switch size {
        case .small: return .caption2
        case .medium: return .caption
        case .large: return .subheadline
        }
    }
    
    private var foregroundColor: Color {
        style.foregroundColor(for: colorScheme)
    }
    
    private var backgroundColor: Color {
        style.backgroundColor(for: colorScheme)
    }
    
    private var horizontalPadding: CGFloat {
        switch size {
        case .small: return 6
        case .medium: return 8
        case .large: return 12
        }
    }
    
    private var verticalPadding: CGFloat {
        switch size {
        case .small: return 2
        case .medium: return 4
        case .large: return 6
        }
    }
    
    private var cornerRadius: CGFloat {
        switch size {
        case .small: return 4
        case .medium: return 6
        case .large: return 8
        }
    }
}

// MARK: - Badge Styles
enum BadgeStyle {
    case primary
    case secondary
    case success
    case warning
    case error
    case info
    case update
    case helper
    
    func backgroundColor(for colorScheme: ColorScheme) -> Color {
        switch self {
        case .primary:
            return ThemeColors.shared(for: colorScheme).accent
            
        case .secondary:
            return ThemeColors.shared(for: colorScheme).secondaryBG
            
        case .success:
            return Color.green.opacity(0.2)
            
        case .warning:
            return Color.orange.opacity(0.2)
            
        case .error:
            return Color.red.opacity(0.2)
            
        case .info:
            return Color.blue.opacity(0.2)
            
        case .update:
            return Color.purple.opacity(0.2)
            
        case .helper:
            return Color.cyan.opacity(0.2)
        }
    }
    
    func foregroundColor(for colorScheme: ColorScheme) -> Color {
        switch self {
        case .primary:
            return .white
            
        case .secondary:
            return ThemeColors.shared(for: colorScheme).primaryText
            
        case .success:
            return Color.green
            
        case .warning:
            return Color.orange
            
        case .error:
            return Color.red
            
        case .info:
            return Color.blue
            
        case .update:
            return Color.purple
            
        case .helper:
            return Color.cyan
        }
    }
}

// MARK: - Badge Sizes
enum BadgeSize {
    case small
    case medium
    case large
}

// MARK: - Convenience Initializers
extension Badge {
    static func primary(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .primary, icon: icon)
    }
    
    static func secondary(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .secondary, icon: icon)
    }
    
    static func success(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .success, icon: icon)
    }
    
    static func warning(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .warning, icon: icon)
    }
    
    static func error(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .error, icon: icon)
    }
    
    static func info(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .info, icon: icon)
    }
    
    static func update(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .update, icon: icon)
    }
    
    static func helper(_ text: String, icon: String? = nil) -> Badge {
        Badge(text: text, style: .helper, icon: icon)
    }
}

// MARK: - Badge Overlay
struct BadgeOverlay: View {
    let text: String
    let style: BadgeStyle
    let count: Int?
    
    @Environment(\.colorScheme) var colorScheme
    
    init(text: String, style: BadgeStyle = .primary, count: Int? = nil) {
        self.text = text
        self.style = style
        self.count = count
    }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Badge(text: text, style: style)
            
            if let count = count, count > 0 {
                Badge(
                    text: "\(count)",
                    style: .error,
                    size: .small
                )
                .offset(x: 4, y: -4)
            }
        }
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: Status
    let size: BadgeSize
    
    enum Status {
        case active
        case inactive
        case pending
        case error
        case warning
        
        var text: String {
            switch self {
            case .active: return "Active"
            case .inactive: return "Inactive"
            case .pending: return "Pending"
            case .error: return "Error"
            case .warning: return "Warning"
            }
        }
        
        var icon: String {
            switch self {
            case .active: return "checkmark.circle.fill"
            case .inactive: return "pause.circle.fill"
            case .pending: return "clock.circle.fill"
            case .error: return "xmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            }
        }
        
        var style: BadgeStyle {
            switch self {
            case .active: return .success
            case .inactive: return .secondary
            case .pending: return .warning
            case .error: return .error
            case .warning: return .warning
            }
        }
    }
    
    init(status: Status, size: BadgeSize = .medium) {
        self.status = status
        self.size = size
    }
    
    var body: some View {
        Badge(
            text: status.text,
            style: status.style,
            size: size,
            icon: status.icon
        )
    }
}

// MARK: - Count Badge
struct CountBadge: View {
    let count: Int
    let maxCount: Int
    let style: BadgeStyle
    
    init(count: Int, maxCount: Int = 99, style: BadgeStyle = .error) {
        self.count = count
        self.maxCount = maxCount
        self.style = style
    }
    
    var body: some View {
        let displayText = count > maxCount ? "\(maxCount)+" : "\(count)"
        
        Badge(
            text: displayText,
            style: style,
            size: .small
        )
    }
}

// MARK: - Progress Badge
struct ProgressBadge: View {
    let progress: Double // 0.0 to 1.0
    let total: Int
    let completed: Int
    
    init(progress: Double, total: Int, completed: Int) {
        self.progress = progress
        self.total = total
        self.completed = completed
    }
    
    var body: some View {
        Badge(
            text: "\(completed)/\(total)",
            style: .info,
            icon: "chart.bar.fill"
        )
    }
}

// MARK: - Animated Badge
struct AnimatedBadge: View {
    let text: String
    let style: BadgeStyle
    let isAnimating: Bool
    
    @State private var scale: CGFloat = 1.0
    
    init(text: String, style: BadgeStyle = .primary, isAnimating: Bool = false) {
        self.text = text
        self.style = style
        self.isAnimating = isAnimating
    }
    
    var body: some View {
        Badge(text: text, style: style)
            .scaleEffect(scale)
            .onAppear {
                if isAnimating {
                    withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) {
                        scale = 1.1
                    }
                }
            }
    }
}

// MARK: - Interactive Badge
struct InteractiveBadge: View {
    let text: String
    let style: BadgeStyle
    let action: () -> Void
    
    @State private var isPressed = false
    
    init(text: String, style: BadgeStyle = .primary, action: @escaping () -> Void) {
        self.text = text
        self.style = style
        self.action = action
    }
    
    var body: some View {
        Badge(text: text, style: style)
            .scaleEffect(isPressed ? 0.95 : 1.0)
            .onTapGesture {
                withAnimation(.easeInOut(duration: 0.1)) {
                    isPressed = true
                }
                
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    withAnimation(.easeInOut(duration: 0.1)) {
                        isPressed = false
                    }
                    action()
                }
            }
    }
}

// MARK: - Badge Group
struct BadgeGroup: View {
    let badges: [Badge]
    let spacing: CGFloat
    let alignment: HorizontalAlignment
    
    init(
        badges: [Badge],
        spacing: CGFloat = 8,
        alignment: HorizontalAlignment = .leading
    ) {
        self.badges = badges
        self.spacing = spacing
        self.alignment = alignment
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: spacing) {
            ForEach(badges.indices, id: \.self) { index in
                badges[index]
            }
        }
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        // Basic badges
        HStack(spacing: 10) {
            Badge.primary("Primary")
            Badge.secondary("Secondary")
            Badge.success("Success")
            Badge.warning("Warning")
            Badge.error("Error")
            Badge.info("Info")
        }
        
        // Badge with icons
        HStack(spacing: 10) {
            Badge.primary("Active", icon: "checkmark.circle.fill")
            Badge.warning("Pending", icon: "clock.circle.fill")
            Badge.error("Error", icon: "xmark.circle.fill")
        }
        
        // Different sizes
        HStack(spacing: 10) {
            Badge.primary("Small", size: .small)
            Badge.primary("Medium", size: .medium)
            Badge.primary("Large", size: .large)
        }
        
        // Status badges
        HStack(spacing: 10) {
            StatusBadge(status: .active)
            StatusBadge(status: .inactive)
            StatusBadge(status: .pending)
            StatusBadge(status: .error)
            StatusBadge(status: .warning)
        }
        
        // Count badges
        HStack(spacing: 10) {
            CountBadge(count: 5)
            CountBadge(count: 99)
            CountBadge(count: 150)
        }
        
        // Animated badge
        AnimatedBadge(text: "Live", style: .error, isAnimating: true)
    }
    .padding()
}
