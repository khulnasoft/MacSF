//
//  EnhancedAccessibility.swift
//  Macsf
//
//  Enhanced accessibility components and utilities
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Accessibility Enhancements
struct AccessibilityEnhancedView<Content: View>: View {
    let content: () -> Content
    let accessibilityLabel: String
    let accessibilityHint: String?
    let accessibilityValue: String?
    
    init(
        accessibilityLabel: String,
        accessibilityHint: String? = nil,
        accessibilityValue: String? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.accessibilityLabel = accessibilityLabel
        self.accessibilityHint = accessibilityHint
        self.accessibilityValue = accessibilityValue
        self.content = content
    }
    
    var body: some View {
        content()
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(accessibilityHint ?? "")
            .accessibilityValue(accessibilityValue ?? "")
    }
}

// MARK: - Accessible Button
struct AccessibleButton: View {
    let title: String
    let systemImage: String?
    let action: () -> Void
    let accessibilityHint: String?
    
    @Environment(\.colorScheme) var colorScheme
    
    init(
        title: String,
        systemImage: String? = nil,
        accessibilityHint: String? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.accessibilityHint = accessibilityHint
        self.action = action
    }
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage = systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .medium))
                }
                
                Text(title)
                    .fontWeight(.medium)
            }
            .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(ThemeColors.shared(for: colorScheme).secondaryBG)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityHint(accessibilityHint ?? "")
    }
}

// MARK: - Accessible Card
struct AccessibleCard<Content: View>: View {
    let title: String
    let subtitle: String?
    let content: () -> Content
    let onTap: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    @State private var isHovered = false
    
    init(
        title: String,
        subtitle: String? = nil,
        onTap: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.onTap = onTap
        self.content = content
    }
    
    var body: some View {
        Group {
            if let onTap = onTap {
                Button(action: onTap) {
                    cardContent
                }
                .buttonStyle(.plain)
            } else {
                cardContent
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(onTap != nil ? "Double tap to open" : "")
    }
    
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                
                Spacer()
                
                if onTap != nil {
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            }
            
            content()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(ThemeColors.shared(for: colorScheme).secondaryBG)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    isHovered ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).border,
                    lineWidth: isHovered ? 2 : 1
                )
        )
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }
    
    private var accessibilityLabel: String {
        if let subtitle = subtitle {
            return "\(title), \(subtitle)"
        }
        return title
    }
}

// MARK: - Voice Over Support
struct VoiceOverHelper {
    static func announce(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
    
    static func screenChanged(to element: Any?) {
        UIAccessibility.post(notification: .screenChanged, argument: element)
    }
    
    static func layoutChanged(to element: Any?) {
        UIAccessibility.post(notification: .layoutChanged, argument: element)
    }
}

// MARK: - Accessibility Settings
struct AccessibilitySettings: ObservableObject {
    @Published var reduceMotion: Bool = false
    @Published var highContrast: Bool = false
    @Published var largeText: Bool = false
    @Published var voiceOverEnabled: Bool = false
    
    init() {
        // Monitor accessibility settings
        NotificationCenter.default.addObserver(
            forName: UIAccessibility.reduceMotionStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.reduceMotion = UIAccessibility.isReduceMotionEnabled
        }
        
        NotificationCenter.default.addObserver(
            forName: UIAccessibility.darkerSystemColorsStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.highContrast = UIAccessibility.isDarkerSystemColorsEnabled
        }
        
        NotificationCenter.default.addObserver(
            forName: UIAccessibility.boldTextStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.largeText = UIAccessibility.isBoldTextEnabled
        }
        
        NotificationCenter.default.addObserver(
            forName: UIAccessibility.voiceOverStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { _ in
            self.voiceOverEnabled = UIAccessibility.isVoiceOverRunning
        }
        
        // Initial values
        reduceMotion = UIAccessibility.isReduceMotionEnabled
        highContrast = UIAccessibility.isDarkerSystemColorsEnabled
        largeText = UIAccessibility.isBoldTextEnabled
        voiceOverEnabled = UIAccessibility.isVoiceOverRunning
    }
}

// MARK: - Accessible Navigation
struct AccessibleNavigationView: View {
    let title: String
    let items: [NavigationItem]
    @Binding var selectedItem: NavigationItem?
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    struct NavigationItem: Identifiable, Equatable {
        let id = UUID()
        let title: String
        let systemImage: String
        let badge: Int?
        let action: () -> Void
        
        static func == (lhs: NavigationItem, rhs: NavigationItem) -> Bool {
            return lhs.id == rhs.id
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)
            
            // Navigation Items
            ForEach(items) { item in
                navigationItem(item)
            }
            
            Spacer()
        }
        .frame(width: 250)
        .background(ThemeColors.shared(for: colorScheme).primaryBG)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Navigation")
    }
    
    private func navigationItem(_ item: NavigationItem) -> some View {
        Button(action: {
            selectedItem = item
            item.action()
            VoiceOverHelper.announce("Selected \(item.title)")
        }) {
            HStack(spacing: 12) {
                Image(systemName: item.systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(selectedItem == item ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).secondaryText)
                    .frame(width: 20)
                
                Text(item.title)
                    .font(.subheadline)
                    .fontWeight(selectedItem == item ? .medium : .regular)
                    .foregroundColor(selectedItem == item ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).primaryText)
                
                Spacer()
                
                if let badge = item.badge, badge > 0 {
                    Text("\(badge)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(ThemeColors.shared(for: colorScheme).accent)
                        .cornerRadius(4)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(selectedItem == item ? ThemeColors.shared(for: colorScheme).accent.opacity(0.1) : Color.clear)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityHint("Double tap to select")
        .accessibilityAddTraits(selectedItem == item ? .isSelected : [])
    }
}

// MARK: - Keyboard Navigation Support
struct KeyboardNavigationHelper: ViewModifier {
    let onNext: (() -> Void)?
    let onPrevious: (() -> Void)?
    let onSelect: (() -> Void)?
    
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeKeyNotification)) { _ in
                // Handle keyboard navigation when window becomes key
            }
    }
}

extension View {
    func keyboardNavigation(
        onNext: (() -> Void)? = nil,
        onPrevious: (() -> Void)? = nil,
        onSelect: (() -> Void)? = nil
    ) -> some View {
        modifier(KeyboardNavigationHelper(
            onNext: onNext,
            onPrevious: onPrevious,
            onSelect: onSelect
        ))
    }
}

// MARK: - Focus Management
struct FocusManager: ObservableObject {
    @Published var focusedElement: String?
    
    func setFocus(_ element: String) {
        focusedElement = element
        VoiceOverHelper.announce("Focused on \(element)")
    }
    
    func clearFocus() {
        focusedElement = nil
    }
    
    func moveFocus(to element: String) {
        setFocus(element)
    }
}

// MARK: - Accessible Form Field
struct AccessibleFormField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    let isSecure: Bool
    let keyboardType: UIKeyboardType?
    let onSubmit: (() -> Void)?
    
    @Environment(\.colorScheme) var colorScheme
    @FocusState private var isFocused: Bool
    
    init(
        title: String,
        placeholder: String,
        text: Binding<String>,
        isSecure: Bool = false,
        keyboardType: UIKeyboardType? = nil,
        onSubmit: (() -> Void)? = nil
    ) {
        self.title = title
        self.placeholder = placeholder
        self._text = text
        self.isSecure = isSecure
        self.keyboardType = keyboardType
        self.onSubmit = onSubmit
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            Group {
                if isSecure {
                    SecureField(placeholder, text: $text)
                } else {
                    TextField(placeholder, text: $text)
                }
            }
            .focused($isFocused)
            .textFieldStyle(RoundedBorderTextFieldStyle())
            .accessibilityLabel(title)
            .accessibilityHint(placeholder)
            .onSubmit {
                onSubmit?()
            }
        }
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        AccessibleButton(
            title: "Delete App",
            systemImage: "trash",
            accessibilityHint: "Deletes the selected application"
        ) {
            // Action
        }
        
        AccessibleCard(
            title: "System Information",
            subtitle: "View detailed system metrics"
        ) {
            Text("Content here")
        }
        
        AccessibleFormField(
            title: "App Name",
            placeholder: "Enter application name",
            text: .constant("")
        )
    }
    .padding()
}
