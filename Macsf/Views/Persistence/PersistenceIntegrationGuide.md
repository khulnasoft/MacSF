# MacSF BlockBlock Persistence Integration Guide

## Overview

This guide documents the integration of BlockBlock-inspired persistence monitoring functionality into MacSF, providing comprehensive security monitoring for persistence mechanisms with modern UI/UX design.

## 🎯 **Features Implemented**

### **Core Persistence Monitoring**
- **Real-time Monitoring**: Continuous monitoring of persistence locations
- **Multiple Persistence Types**: Launchd, login items, cron jobs, kernel extensions, background tasks, processes
- **Rule-based Control**: Create rules to allow, block, or alert on persistence events
- **Event Logging**: Comprehensive logging of all persistence events
- **Alert System**: Interactive alerts for new persistence events

### **Advanced Features**
- **Code Signing Verification**: Automatic verification of code signatures
- **User-based Rules**: Rules specific to users or system-wide
- **Pattern Matching**: Flexible pattern matching for paths and processes
- **Severity Levels**: Risk assessment and prioritization
- **Auto-blocking**: Automatic blocking of unsigned or high-risk items

### **User Experience Enhancements**
- **Modern UI/UX**: Enhanced card-based layouts with smooth animations
- **Accessibility**: Full VoiceOver support and keyboard navigation
- **Real-time Updates**: Live monitoring with instant feedback
- **Intuitive Controls**: Easy-to-use rule creation and management

## 📁 **Architecture Overview**

### **Core Components**

```
Logic/Persistence/
├── PersistenceManager.swift          # Core persistence management
├── PersistenceRule.swift             # Rule data model
├── PersistenceEvent.swift            # Event data model
├── PersistenceMonitor.swift           # Monitoring system
└── PersistenceAlertManager.swift     # Alert system

Views/Persistence/
├── PersistenceDashboardView.swift    # Main dashboard
├── PersistenceRulesView.swift        # Rules management
├── PersistenceSettingsView.swift     # Configuration
└── PersistenceAlertView.swift        # Persistence alerts
```

### **Integration Points**

#### **1. App State Integration**
- Added `persistence` case to `CurrentPage` enum
- Integrated persistence manager into main app environment
- Added persistence navigation to main window

#### **2. UI Integration**
- Persistence dashboard accessible from main navigation
- Consistent theming with existing MacSF design
- Enhanced UI components from previous improvements

#### **3. Data Management**
- Persistent rule storage in user documents
- Event logging with automatic cleanup
- Settings synchronization with app preferences

## 🔧 **Implementation Details**

### **PersistenceManager.swift**

The core persistence management system with the following responsibilities:

```swift
@MainActor
class PersistenceManager: ObservableObject {
    // Published properties for UI binding
    @Published var rules: [PersistenceRule] = []
    @Published var events: [PersistenceEvent] = []
    @Published var isEnabled: Bool = false
    
    // Rule management
    func addRule(_ rule: PersistenceRule)
    func removeRule(_ rule: PersistenceRule)
    func updateRule(_ rule: PersistenceRule)
    
    // Event handling
    func addEvent(_ event: PersistenceEvent)
    func clearEvents()
    
    // Monitoring control
    func enablePersistenceMonitoring()
    func disablePersistenceMonitoring()
}
```

### **PersistenceRule.swift**

Comprehensive rule model supporting various rule types:

```swift
struct PersistenceRule: Identifiable, Codable {
    let id: UUID
    var action: PersistenceAction        // allow/block/alert
    var type: PersistenceType           // launchd/loginItem/cronJob/etc
    var scope: RuleScope                // all/path/process/codeSigning/user
    var pattern: String                 // Matching pattern
    var severity: RuleSeverity          // Risk level
}
```

### **PersistenceEvent.swift**

Event model for tracking persistence events:

```swift
struct PersistenceEvent: Identifiable, Codable {
    let type: PersistenceType
    let processName: String
    let processPath: String
    let filePath: String?
    let userName: String
    let timestamp: Date
    let userAction: PersistenceAction?
    let signerInfo: CodeSigningInfo?
}
```

### **PersistenceMonitor.swift**

Monitoring system with specialized monitors for different persistence types:

```swift
class PersistenceMonitor: ObservableObject {
    let type: PersistenceType
    var isActive: Bool = false
    var eventHandler: ((PersistenceEvent) -> Void)?
    
    func start(eventHandler: @escaping (PersistenceEvent) -> Void)
    func stop()
}
```

## 🎨 **UI/UX Components**

### **PersistenceDashboardView.swift**

Main dashboard providing:
- **Status Overview**: Real-time persistence monitoring status
- **Activity Charts**: Visual representation of persistence events
- **Recent Events**: List of recent persistence events
- **Quick Actions**: Easy access to common tasks

### **PersistenceRulesView.swift**

Comprehensive rule management with:
- **Search and Filtering**: Advanced filtering capabilities
- **Bulk Operations**: Multi-select for batch operations
- **Rule Creation**: Intuitive rule creation wizard
- **Rule Details**: Detailed rule information and editing

### **PersistenceSettingsView.swift**

Configuration interface for:
- **Monitoring Settings**: Enable/disable monitoring types
- **Alert Settings**: Alert preferences and auto-blocking
- **Advanced Options**: Expert configuration
- **Danger Zone**: Reset and clear functions

### **PersistenceAlertView.swift**

Interactive alert system featuring:
- **Event Details**: Comprehensive persistence event information
- **Quick Decisions**: Allow/block with rule creation
- **Rule Options**: Scope and pattern configuration
- **Security Indicators**: Visual risk level indicators

## 🔐 **Security Features**

### **Persistence Types Monitored**

#### **1. Launchd Services**
- System and user launch daemons
- Launch agents
- Automatic service loading/unloading detection

#### **2. Login Items**
- Login items and startup applications
- System and user login preferences
- Automatic login item detection

#### **3. Cron Jobs**
- System and user cron jobs
- Schedule modifications
- Command execution monitoring

#### **4. Kernel Extensions**
- Kernel extension loading/unloading
- System integrity monitoring
- Unsigned kext detection

#### **5. Background Tasks**
- Background task management
- Service registration monitoring
- Process persistence detection

#### **6. Process Monitoring**
- Suspicious process detection
- Process creation monitoring
- Parent process tracking

### **Security Enhancements**

#### **Code Signing Verification**
- Automatic verification of code signatures
- Different handling for Apple, Developer ID, and unsigned code
- Real-time signature validation

#### **Risk Assessment**
- Automatic risk level assignment
- High-risk mechanism identification
- Severity-based alerting

#### **Pattern Matching**
- Flexible pattern matching for paths and processes
- Wildcard support for complex rules
- Regex-based matching options

## 🚀 **Usage Guide**

### **Getting Started**

#### **1. Enable Persistence Monitoring**
```swift
// Enable persistence monitoring
PersistenceManager.shared.enablePersistenceMonitoring()
```

#### **2. Create Basic Rules**
```swift
// Block unsigned kernel extensions
let rule = PersistenceRule(
    name: "Block Unsigned Kexts",
    action: .block,
    type: .kext,
    scope: .codeSigning,
    pattern: "unsigned"
)
PersistenceManager.shared.addRule(rule)
```

#### **3. Monitor Events**
```swift
// Access recent events
let recentEvents = PersistenceManager.shared.recentEvents
let highRiskEvents = PersistenceManager.shared.highRiskEvents
```

### **Advanced Usage**

#### **Custom Rule Creation**
```swift
// Alert on user launchd items
let rule = PersistenceRule(
    name: "Alert User Launchd",
    action: .alert,
    type: .launchd,
    scope: .path,
    pattern: "/Library/LaunchDaemons/*"
)
```

#### **Event Monitoring**
```swift
// Monitor for specific events
PersistenceManager.shared.$events
    .compactMap { $0.last }
    .sink { event in
        // Handle new events
        if event.isHighRisk {
            // Handle high-risk events
        }
    }
```

## 📊 **Monitoring and Analytics**

### **Dashboard Statistics**
- **Total Rules**: Overall rule count
- **Active Rules**: Currently enabled rules
- **Blocked Events**: Number of blocked persistence attempts
- **High Risk Events**: High-risk persistence attempts
- **Recent Activity**: Last 24 hours of activity

### **Event Analytics**
- **Time-based Analysis**: Activity over time periods
- **Type Distribution**: Persistence type breakdown
- **Risk Analysis**: Risk level distribution
- **User Activity**: User-specific persistence events

### **Performance Metrics**
- **Rule Evaluation Speed**: Average rule matching time
- **Memory Usage**: Persistence system memory consumption
- **Event Processing**: Events processed per second
- **UI Responsiveness**: Interface performance metrics

## 🔧 **Configuration Options**

### **Monitoring Settings**
- **Persistence Types**: Enable/disable specific persistence type monitoring
- **Scan Frequency**: Monitoring interval configuration
- **Resource Limits**: Memory and CPU usage limits
- **Background Processing**: Background monitoring options

### **Alert Settings**
- **Alert Display**: Show/hide persistence alerts
- **Auto-blocking**: Automatic blocking of unsigned items
- **Notification Settings**: System notification preferences
- **Alert Timeout**: Alert auto-dismiss timing

### **Rule Management**
- **Default Rules**: Pre-configured security rules
- **Rule Import/Export**: Backup and share rules
- **Rule Validation**: Rule syntax and validity checking
- **Rule Testing**: Test rules against sample events

## 🛡️ **Security Best Practices**

### **Rule Management**
1. **Principle of Least Privilege**: Only allow necessary persistence
2. **Regular Review**: Periodically review and update rules
3. **Default Deny**: Block by default, allow only explicitly
4. **Code Signing Verification**: Always verify code signatures
5. **Risk-based Approach**: Prioritize high-risk persistence mechanisms

### **Monitoring**
1. **Comprehensive Coverage**: Monitor all persistence locations
2. **Real-time Detection**: Immediate alerting for new persistence
3. **Event Correlation**: Correlate related persistence events
4. **Audit Trail**: Maintain comprehensive event logs
5. **Regular Analysis**: Analyze patterns and trends

### **Maintenance**
1. **Rule Cleanup**: Remove outdated or unnecessary rules
2. **Event Management**: Manage event log sizes and retention
3. **Performance Monitoring**: Monitor system performance impact
4. **Security Updates**: Keep security definitions updated
5. **Backup Rules**: Regular backup of security rules

## 🔄 **Integration with Existing Features**

### **App Management Integration**
- **App Persistence**: Automatic monitoring of app persistence mechanisms
- **Bundle Analysis**: Integration with app bundle information
- **Deletion Handling**: Automatic cleanup of app persistence on deletion

### **System Integration**
- **Startup Integration**: Automatic persistence monitoring on system startup
- **Permission Handling**: Integration with system permissions
- **Resource Management**: Efficient resource usage monitoring

### **UI Integration**
- **Navigation Integration**: Added to main navigation system
- **Theme Consistency**: Consistent with MacSF theming
- **Accessibility**: Full accessibility support

## 🚀 **Future Enhancements**

### **Planned Features**
- **Machine Learning**: Intelligent persistence threat detection
- **Behavioral Analysis**: Application behavior pattern analysis
- **Threat Intelligence**: Integration with threat intelligence feeds
- **Advanced Analytics**: More sophisticated analytics and reporting

### **Extension Points**
- **Plugin System**: Third-party persistence monitor extensions
- **API Integration**: External management APIs
- **Automation**: Scriptable rule management
- **Cloud Sync**: Rule synchronization across devices

## 📚 **Resources and Documentation**

### **API Documentation**
- **PersistenceManager API**: Complete API reference
- **Rule Creation Guide**: Detailed rule creation documentation
- **Event Handling**: Event processing documentation
- **Configuration Guide**: Settings and options documentation

### **Troubleshooting**
- **Common Issues**: Frequently encountered problems
- **Performance Tuning**: Optimization guidelines
- **Debug Mode**: Debugging and troubleshooting
- **Support**: Getting help and support

### **Security Resources**
- **Security Best Practices**: Recommended configurations
- **Threat Modeling**: Security threat analysis
- **Compliance**: Regulatory compliance information
- **Audit Guidelines**: Security audit procedures

This comprehensive persistence monitoring integration provides MacSF with enterprise-grade security capabilities while maintaining the excellent user experience and design consistency of the existing application.
