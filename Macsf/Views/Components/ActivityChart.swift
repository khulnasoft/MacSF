//
//  ActivityChart.swift
//  Macsf
//
//  Fallback activity chart component for compatibility
//  Created by UI Enhancement on 1/28/26.
//

import SwiftUI

// MARK: - Activity Chart
struct ActivityChart: View {
    let data: [ChartDataPoint]
    let title: String
    let color: Color
    
    @Environment(\.colorScheme) var colorScheme
    
    init(data: [ChartDataPoint], title: String = "Activity", color: Color = .blue) {
        self.data = data
        self.title = title
        self.color = color
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            if data.isEmpty {
                emptyStateView
            } else {
                chartView
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 40))
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            
            Text("No data available")
                .font(.subheadline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }
    
    private var chartView: some View {
        GeometryReader { geometry in
            let maxValue = data.map(\.value).max() ?? 1
            let barWidth = geometry.size.width / CGFloat(data.count)
            
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(data.indices, id: \.self) { index in
                    let point = data[index]
                    let barHeight = (point.value / maxValue) * geometry.size.height
                    
                    VStack(spacing: 2) {
                        Rectangle()
                            .fill(color)
                            .frame(width: max(barWidth - 4, 1), height: barHeight)
                            .cornerRadius(2)
                        
                        if index % max(1, data.count / 10) == 0 {
                            Text(point.label)
                                .font(.caption2)
                                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                                .rotationEffect(.degrees(-45))
                                .frame(width: barWidth * 2)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 200)
        .padding(.horizontal, 8)
    }
}

// MARK: - Line Chart
struct LineChart: View {
    let data: [ChartDataPoint]
    let title: String
    let color: Color
    
    @Environment(\.colorScheme) var colorScheme
    
    init(data: [ChartDataPoint], title: String = "Activity", color: Color = .blue) {
        self.data = data
        self.title = title
        self.color = color
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            if data.isEmpty {
                emptyStateView
            } else {
                lineChartView
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 40))
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            
            Text("No data available")
                .font(.subheadline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }
    
    private var lineChartView: some View {
        GeometryReader { geometry in
            let maxValue = data.map(\.value).max() ?? 1
            let stepX = geometry.size.width / CGFloat(data.count - 1)
            
            ZStack {
                // Grid lines
                Path { path in
                    for i in 0..<5 {
                        let y = geometry.size.height * CGFloat(i) / 4
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: geometry.size.width, y: y))
                    }
                }
                .stroke(ThemeColors.shared(for: colorScheme).border.opacity(0.3), lineWidth: 1)
                
                // Line
                Path { path in
                    for (index, point) in data.enumerated() {
                        let x = CGFloat(index) * stepX
                        let y = geometry.size.height - (point.value / maxValue) * geometry.size.height
                        
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(color, lineWidth: 2)
                
                // Data points
                ForEach(data.indices, id: \.self) { index in
                    let point = data[index]
                    let x = CGFloat(index) * stepX
                    let y = geometry.size.height - (point.value / maxValue) * geometry.size.height
                    
                    Circle()
                        .fill(color)
                        .frame(width: 6, height: 6)
                        .position(x: x, y: y)
                }
            }
        }
        .frame(height: 200)
        .padding(.horizontal, 8)
    }
}

// MARK: - Pie Chart
struct PieChart: View {
    let data: [PieChartDataPoint]
    let title: String
    
    @Environment(\.colorScheme) var colorScheme
    
    init(data: [PieChartDataPoint], title: String = "Distribution") {
        self.data = data
        self.title = title
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
            
            if data.isEmpty {
                emptyStateView
            } else {
                HStack(spacing: 20) {
                    pieChartView
                    legendView
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.pie")
                .font(.system(size: 40))
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
            
            Text("No data available")
                .font(.subheadline)
                .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
        }
        .frame(height: 200)
        .frame(maxWidth: .infinity)
    }
    
    private var pieChartView: some View {
        GeometryReader { geometry in
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = min(geometry.size.width, geometry.size.height) / 2 - 20
            
            let total = data.map(\.value).reduce(0, +)
            var startAngle: Double = -90
            
            ZStack {
                ForEach(data.indices, id: \.self) { index in
                    let point = data[index]
                    let percentage = point.value / total
                    let endAngle = startAngle + (percentage * 360)
                    
                    Path { path in
                        path.move(to: center)
                        path.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(startAngle),
                            endAngle: .degrees(endAngle),
                            clockwise: false
                        )
                        path.closeSubpath()
                    }
                    .fill(point.color)
                    
                    startAngle = endAngle
                }
            }
        }
        .frame(width: 150, height: 150)
    }
    
    private var legendView: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(data.indices, id: \.self) { index in
                let point = data[index]
                HStack(spacing: 8) {
                    Circle()
                        .fill(point.color)
                        .frame(width: 12, height: 12)
                    
                    Text(point.label)
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).primaryText)
                    
                    Spacer()
                    
                    Text("\(point.value)")
                        .font(.caption)
                        .foregroundColor(ThemeColors.shared(for: colorScheme).secondaryText)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Data Models
struct ChartDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
}

struct PieChartDataPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

// MARK: - Chart Extensions
extension Array where Element == FirewallEvent {
    func toChartData(for timeRange: TimeRange = .day) -> [ChartDataPoint] {
        let calendar = Calendar.current
        let now = Date()
        let timeInterval: TimeInterval
        
        switch timeRange {
        case .hour:
            timeInterval = 3600
        case .day:
            timeInterval = 86400
        case .week:
            timeInterval = 604800
        case .month:
            timeInterval = 2592000
        }
        
        let startTime = now.addingTimeInterval(-timeInterval)
        let filteredEvents = filter { $0.timestamp >= startTime }
        
        // Group events by hour
        let groupedEvents = Dictionary(grouping: filteredEvents) { event in
            calendar.component(.hour, from: event.timestamp)
        }
        
        return (0..<24).map { hour in
            let count = groupedEvents[hour]?.count ?? 0
            return ChartDataPoint(label: "\(hour):00", value: Double(count))
        }
    }
    
    func toPieChartData() -> [PieChartDataPoint] {
        let allowedCount = filter { $0.isAllowed }.count
        let blockedCount = filter { $0.isBlocked }.count
        let pendingCount = filter { $0.isPending }.count
        
        return [
            PieChartDataPoint(label: "Allowed", value: Double(allowedCount), color: .green),
            PieChartDataPoint(label: "Blocked", value: Double(blockedCount), color: .red),
            PieChartDataPoint(label: "Pending", value: Double(pendingCount), color: .orange)
        ]
    }
}

// MARK: - Time Range
enum TimeRange {
    case hour
    case day
    case week
    case month
}

// MARK: - Preview
#Preview {
    VStack(spacing: 20) {
        // Bar chart
        ActivityChart(
            data: [
                ChartDataPoint(label: "00:00", value: 10),
                ChartDataPoint(label: "06:00", value: 25),
                ChartDataPoint(label: "12:00", value: 40),
                ChartDataPoint(label: "18:00", value: 30),
                ChartDataPoint(label: "24:00", value: 15)
            ],
            title: "Network Activity (24h)"
        )
        
        // Line chart
        LineChart(
            data: [
                ChartDataPoint(label: "Mon", value: 20),
                ChartDataPoint(label: "Tue", value: 35),
                ChartDataPoint(label: "Wed", value: 30),
                ChartDataPoint(label: "Thu", value: 45),
                ChartDataPoint(label: "Fri", value: 40)
            ],
            title: "Weekly Trend"
        )
        
        // Pie chart
        PieChart(
            data: [
                PieChartDataPoint(label: "Allowed", value: 150, color: .green),
                PieChartDataPoint(label: "Blocked", value: 50, color: .red),
                PieChartDataPoint(label: "Pending", value: 25, color: .orange)
            ],
            title: "Connection Types"
        )
    }
    .padding()
}
