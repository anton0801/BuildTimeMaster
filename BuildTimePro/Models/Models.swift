import SwiftUI
import Foundation

// MARK: - Project
struct Project: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var description: String = ""
    var startDate: Date = Date()
    var stages: [Stage] = []
    var createdAt: Date = Date()
    var colorHex: String = "#F97316"

    var totalDuration: Int { stages.reduce(0) { $0 + $1.plannedDuration } }
    var completedStages: Int { stages.filter { $0.status == .done }.count }
    var progress: Double {
        guard !stages.isEmpty else { return 0 }
        return Double(completedStages) / Double(stages.count)
    }
    var endDate: Date {
        Calendar.current.date(byAdding: .day, value: totalDuration, to: startDate) ?? startDate
    }
    var hasDelays: Bool { stages.contains { $0.isDelayed } }
    var totalDelay: Int { stages.reduce(0) { $0 + $1.delayDays } }

    static func == (lhs: Project, rhs: Project) -> Bool { lhs.id == rhs.id }
}

// MARK: - Stage
struct Stage: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var plannedDuration: Int // days
    var actualDuration: Int? = nil
    var status: StageStatus = .planned
    var startDate: Date = Date()
    var dependencyIDs: [UUID] = []
    var tasks: [Task] = []
    var notes: String = ""
    var order: Int = 0

    var isDelayed: Bool {
        guard status == .inProgress else { return false }
        let expectedEnd = Calendar.current.date(byAdding: .day, value: plannedDuration, to: startDate) ?? startDate
        return Date() > expectedEnd
    }

    var delayDays: Int {
        guard isDelayed else { return 0 }
        let expectedEnd = Calendar.current.date(byAdding: .day, value: plannedDuration, to: startDate) ?? startDate
        return Calendar.current.dateComponents([.day], from: expectedEnd, to: Date()).day ?? 0
    }

    var plannedEndDate: Date {
        Calendar.current.date(byAdding: .day, value: plannedDuration, to: startDate) ?? startDate
    }

    var actualEndDate: Date? {
        guard let actual = actualDuration else { return nil }
        return Calendar.current.date(byAdding: .day, value: actual, to: startDate)
    }

    var progressPercent: Double {
        guard status == .inProgress else {
            return status == .done ? 1.0 : 0.0
        }
        let elapsed = Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
        return min(Double(elapsed) / Double(plannedDuration), 1.0)
    }

    static func == (lhs: Stage, rhs: Stage) -> Bool { lhs.id == rhs.id }
}

// MARK: - Stage Status
enum StageStatus: String, Codable, CaseIterable {
    case planned    = "planned"
    case inProgress = "inProgress"
    case done       = "done"
    case delayed    = "delayed"

    var label: String {
        switch self {
        case .planned:    return "Planned"
        case .inProgress: return "In Progress"
        case .done:       return "Done"
        case .delayed:    return "Delayed"
        }
    }

    var color: Color {
        switch self {
        case .planned:    return .statusPlanned
        case .inProgress: return .statusInProgress
        case .done:       return .statusDone
        case .delayed:    return .statusDelay
        }
    }

    var icon: String {
        switch self {
        case .planned:    return "clock"
        case .inProgress: return "arrow.triangle.2.circlepath"
        case .done:       return "checkmark.circle.fill"
        case .delayed:    return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Task
struct Task: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var name: String
    var isCompleted: Bool = false
    var dueDate: Date? = nil
    var priority: TaskPriority = .medium
    var stageID: UUID
    var projectID: UUID
    var notes: String = ""
    var createdAt: Date = Date()

    static func == (lhs: Task, rhs: Task) -> Bool { lhs.id == rhs.id }
}

enum TaskPriority: String, Codable, CaseIterable {
    case low = "low"
    case medium = "medium"
    case high = "high"

    var label: String { rawValue.capitalized }
    var color: Color {
        switch self {
        case .low:    return .statusDone
        case .medium: return .statusPlanned
        case .high:   return .statusDelay
        }
    }
}

// MARK: - Delay
struct DelayRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var stageID: UUID
    var projectID: UUID
    var stageName: String
    var delayDays: Int
    var reason: String = ""
    var category: DelayCategory = .other
    var recordedAt: Date = Date()
    var resolved: Bool = false
}

enum DelayCategory: String, Codable, CaseIterable {
    case materials   = "materials"
    case weather     = "weather"
    case workforce   = "workforce"
    case permits     = "permits"
    case design      = "design"
    case other       = "other"

    var label: String {
        switch self {
        case .materials:  return "Materials"
        case .weather:    return "Weather"
        case .workforce:  return "Workforce"
        case .permits:    return "Permits"
        case .design:     return "Design Change"
        case .other:      return "Other"
        }
    }
    var icon: String {
        switch self {
        case .materials:  return "shippingbox"
        case .weather:    return "cloud.rain"
        case .workforce:  return "person.3"
        case .permits:    return "doc.badge.clock"
        case .design:     return "pencil.and.ruler"
        case .other:      return "questionmark.circle"
        }
    }
}

// MARK: - Activity
struct ActivityRecord: Identifiable, Codable {
    var id: UUID = UUID()
    var type: ActivityType
    var description: String
    var projectID: UUID?
    var timestamp: Date = Date()
}

enum ActivityType: String, Codable {
    case projectCreated = "projectCreated"
    case stageAdded     = "stageAdded"
    case stageCompleted = "stageCompleted"
    case delayRecorded  = "delayRecorded"
    case taskCompleted  = "taskCompleted"
    case autoAdjusted   = "autoAdjusted"

    var icon: String {
        switch self {
        case .projectCreated: return "folder.badge.plus"
        case .stageAdded:     return "plus.circle"
        case .stageCompleted: return "checkmark.circle.fill"
        case .delayRecorded:  return "exclamationmark.triangle"
        case .taskCompleted:  return "checkmark.square"
        case .autoAdjusted:   return "arrow.triangle.2.circlepath"
        }
    }

    var color: Color {
        switch self {
        case .projectCreated: return .accentBlue
        case .stageAdded:     return .accentOrange
        case .stageCompleted: return .statusDone
        case .delayRecorded:  return .statusDelay
        case .taskCompleted:  return .statusDone
        case .autoAdjusted:   return .statusPlanned
        }
    }
}
