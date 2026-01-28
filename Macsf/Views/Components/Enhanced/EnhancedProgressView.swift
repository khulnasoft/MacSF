//
//  EnhancedProgressView.swift
//  Macsf
//
//  Enhanced progress indicators with improved UX and accessibility
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Progress Styles
enum ProgressStyle {
    case linear
    case circular
    case pulse
    case steps
    case segmented
}

// MARK: - Enhanced Progress View
struct EnhancedProgressView: View {
    let value: Double
    let total: Double
    let style: ProgressStyle
    let title: String?
    let subtitle: String?
    let showPercentage: Bool
    let showSteps: Bool
    let steps: [String]?
    let currentStep: Int?
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    init(
        value: Double,
        total: Double = 1.0,
        style: ProgressStyle = .linear,
        title: String? = nil,
        subtitle: String? = nil,
        showPercentage: Bool = true,
        showSteps: Bool = false,
        steps: [String]? = nil,
        currentStep: Int? = nil
    ) {
        self.value = value
        self.total = total
        self.style = style
        self.title = title
        self.subtitle = subtitle
        self.showPercentage = showPercentage
        self.showSteps = showSteps
        self.steps = steps
        self.currentStep = currentStep
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Title and Subtitle
            if let title = title {
                VStack(spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                    }
                }
            }
            
            // Progress Indicator
            progressIndicator
            
            // Progress Info
            progressInfo
            
            // Steps (if shown)
            if showSteps, let steps = steps {
                stepsView(steps: steps)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(progressAccessibilityLabel)
        .accessibilityValue(progressAccessibilityValue)
    }
    
    private var progressIndicator: some View {
        Group {
            switch style {
            case .linear:
                linearProgress
            case .circular:
                circularProgress
            case .pulse:
                pulseProgress
            case .steps:
                stepsProgress
            case .segmented:
                segmentedProgress
            }
        }
    }
    
    private var linearProgress: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                // Background
                RoundedRectangle(cornerRadius: 4)
                    .fill(ThemeColors.shared(for: colorScheme).tertiaryBG)
                
                // Progress
                RoundedRectangle(cornerRadius: 4)
                    .fill(ThemeColors.shared(for: colorScheme).accent)
                    .frame(width: geometry.size.width * progressFraction)
                    .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: progressFraction)
            }
        }
        .frame(height: 8)
    }
    
    private var circularProgress: some View {
        ZStack {
            // Background Circle
            Circle()
                .stroke(ThemeColors.shared(for: colorScheme).tertiaryBG, lineWidth: 4)
            
            // Progress Circle
            Circle()
                .trim(from: 0, to: progressFraction)
                .stroke(
                    ThemeColors.shared(for: colorScheme).accent,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: progressFraction)
            
            // Center Text
            if showPercentage {
                Text("\(Int(progressFraction * 100))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            }
        }
        .frame(width: 60, height: 60)
    }
    
    private var pulseProgress: some View {
        ZStack {
            Circle()
                .fill(ThemeColors.shared(for: colorScheme).accent.opacity(0.3))
                .frame(width: 40, height: 40)
                .scaleEffect(1.0 + progressFraction * 0.5)
                .opacity(1.0 - progressFraction * 0.5)
                .animation(
                    .easeInOut(duration: 1.0)
                    .repeatForever(autoreverses: false),
                    value: progressFraction
                )
            
            Circle()
                .fill(ThemeColors.shared(for: colorScheme).accent)
                .frame(width: 20, height: 20)
        }
    }
    
    private var stepsProgress: some View {
        HStack(spacing: 4) {
            ForEach(0..<Int(total), id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(index < Int(value) ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).tertiaryBG)
                    .frame(width: 20, height: 4)
                    .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: value)
            }
        }
    }
    
    private var segmentedProgress: some View {
        GeometryReader { geometry in
            HStack(spacing: 2) {
                ForEach(0..<Int(total), id: \.self) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(index < Int(value) ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).tertiaryBG)
                        .frame(width: geometry.size.width / total - 2, height: 6)
                        .animation(.easeInOut(duration: animationEnabled ? 0.3 : 0), value: value)
                }
            }
        }
        .frame(height: 6)
    }
    
    private var progressInfo: some View {
        HStack {
            if showPercentage {
                Text("\(Int(progressFraction * 100))%")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            }
            
            Spacer()
            
            Text("\(Int(value)) / \(Int(total))")
                .font(.caption)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
        }
    }
    
    private func stepsView(steps: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                HStack(spacing: 8) {
                    // Step Circle
                    ZStack {
                        Circle()
                            .stroke(
                                index < Int(value) ? ThemeColors.shared(for: colorScheme).accent : ThemeColors.shared(for: colorScheme).border,
                                lineWidth: 2
                            )
                            .frame(width: 20, height: 20)
                        
                        if index < Int(value) {
                            Image(systemName: "checkmark")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).accent)
                        } else {
                            Text("\(index + 1)")
                                .font(.caption2)
                                .fontWeight(.medium)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                        }
                    }
                    
                    // Step Text
                    Text(step)
                        .font(.subheadline)
                        .foregroundColor(index == currentStep ? ThemeColors.shared(for: colorScheme).primaryText : ThemeColors.shared(for: colorScheme).secondaryText)
                        .fontWeight(index == currentStep ? .medium : .regular)
                    
                    Spacer()
                }
            }
        }
    }
    
    private var progressFraction: Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }
    
    private var progressAccessibilityLabel: String {
        if let title = title {
            return title
        }
        return "Progress"
    }
    
    private var progressAccessibilityValue: String {
        let percentage = Int(progressFraction * 100)
        if let subtitle = subtitle {
            return "\(percentage) percent, \(subtitle)"
        }
        return "\(percentage) percent complete"
    }
}

// MARK: - Indeterminate Progress View
struct IndeterminateProgressView: View {
    let title: String?
    let style: ProgressStyle
    
    @Environment(\.colorScheme) var colorScheme
    @State private var animationPhase = 0.0
    
    var body: some View {
        VStack(spacing: 12) {
            if let title = title {
                Text(title)
                    .font(.headline)
                    .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            }
            
            Group {
                switch style {
                case .linear:
                    linearIndeterminate
                case .circular:
                    circularIndeterminate
                case .pulse:
                    pulseIndeterminate
                default:
                    linearIndeterminate
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title ?? "Loading")
        .accessibilityValue("In progress")
    }
    
    private var linearIndeterminate: some View {
        GeometryReader { geometry in
            HStack(spacing: 0) {
                ForEach(0..<3) { index in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(ThemeColors.shared(for: colorScheme).accent)
                        .frame(width: geometry.size.width / 3)
                        .offset(x: geometry.size.width * progressOffset(for: index))
                        .animation(
                            .easeInOut(duration: 1.5)
                            .repeatForever(autoreverses: false)
                            .delay(Double(index) * 0.2),
                            value: animationPhase
                        )
                }
            }
            .clipped()
        }
        .frame(height: 8)
        .onAppear {
            animationPhase = 1.0
        }
    }
    
    private var circularIndeterminate: some View {
        ZStack {
            Circle()
                .stroke(ThemeColors.shared(for: colorScheme).tertiaryBG, lineWidth: 4)
            
            Circle()
                .trim(from: 0, to: 0.3)
                .stroke(
                    ThemeColors.shared(for: colorScheme).accent,
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                .rotationEffect(.degrees(animationPhase * 360))
                .animation(
                    .linear(duration: 1.0)
                    .repeatForever(autoreverses: false),
                    value: animationPhase
                )
        }
        .frame(width: 60, height: 60)
        .onAppear {
            animationPhase = 1.0
        }
    }
    
    private var pulseIndeterminate: some View {
        Circle()
            .fill(ThemeColors.shared(for: colorScheme).accent.opacity(0.6))
            .frame(width: 40, height: 40)
            .scaleEffect(1.0 + sin(animationPhase) * 0.3)
            .opacity(0.6 + sin(animationPhase) * 0.4)
            .animation(
                .easeInOut(duration: 1.5)
                .repeatForever(autoreverses: false),
                value: animationPhase
            )
            .onAppear {
                animationPhase = 1.0
            }
    }
    
    private func progressOffset(for index: Int) -> CGFloat {
        let phase = (animationPhase + Double(index) * 0.33).truncatingRemainder(dividingBy: 1.0)
        return phase * 2.0 - 1.0
    }
}

// MARK: - Progress Button
struct ProgressButton: View {
    let title: String
    let isLoading: Bool
    let progress: Double?
    let action: () -> Void
    
    @Environment(\.colorScheme) var colorScheme
    @AppStorage("settings.interface.animationEnabled") private var animationEnabled: Bool = true
    
    var body: some View {
        Button(action: isLoading ? {} : action) {
            HStack(spacing: 8) {
                if isLoading {
                    if let progress = progress {
                        CircularProgress(value: progress, size: 16)
                    } else {
                        IndeterminateCircularProgress(size: 16)
                    }
                } else {
                    Image(systemName: "play.fill")
                        .font(.caption)
                }
                
                Text(title)
                    .fontWeight(.medium)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isLoading ? ThemeColors.shared(for: colorScheme).accent.opacity(0.6) : ThemeColors.shared(for: colorScheme).accent)
            )
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .scaleEffect(isLoading ? 0.98 : 1.0)
        .animation(.easeInOut(duration: animationEnabled ? 0.2 : 0), value: isLoading)
    }
}

// MARK: - Helper Components
private struct CircularProgress: View {
    let value: Double
    let size: CGFloat
    
    @Environment(\.colorScheme) var colorScheme
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 2)
            
            Circle()
                .trim(from: 0, to: value)
                .stroke(
                    Color.white,
                    style: StrokeStyle(lineWidth: 2, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}

private struct IndeterminateCircularProgress: View {
    let size: CGFloat
    @State private var rotation = 0.0
    
    var body: some View {
        Circle()
            .stroke(Color.white.opacity(0.3), lineWidth: 2)
            .frame(width: size, height: size)
            .overlay(
                Circle()
                    .trim(from: 0, to: 0.3)
                    .stroke(
                        Color.white,
                        style: StrokeStyle(lineWidth: 2, lineCap: .round)
                    )
                    .rotationEffect(.degrees(rotation))
            )
            .onAppear {
                withAnimation(.linear(duration: 1.0).repeatForever(autoreverses: false)) {
                    rotation = 360
                }
            }
    }
}

// MARK: - Preview
#Preview {
    VStack(spacing: 30) {
        EnhancedProgressView(
            value: 0.7,
            total: 1.0,
            style: .linear,
            title: "Loading Applications",
            subtitle: "70% complete"
        )
        
        EnhancedProgressView(
            value: 0.4,
            style: .circular,
            showPercentage: true
        )
        
        EnhancedProgressView(
            value: 2,
            total: 5,
            style: .steps,
            showSteps: true,
            steps: ["Scanning", "Analyzing", "Processing", "Finalizing", "Complete"],
            currentStep: 2
        )
        
        ProgressButton(
            title: "Start Process",
            isLoading: false,
            progress: nil
        ) {
            // Action
        }
    }
    .padding()
}
