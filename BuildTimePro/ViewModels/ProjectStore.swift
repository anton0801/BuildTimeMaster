import SwiftUI
import Combine

class ProjectStore: ObservableObject {
    @Published var projects: [Project] = []
    @Published var activityLog: [ActivityRecord] = []
    @Published var delays: [DelayRecord] = []

    private let projectsKey = "btp_projects"
    private let activityKey = "btp_activity"
    private let delaysKey   = "btp_delays"

    init() { load() }

    // MARK: - Persistence
    func save() {
        if let data = try? JSONEncoder().encode(projects) { UserDefaults.standard.set(data, forKey: projectsKey) }
        if let data = try? JSONEncoder().encode(activityLog) { UserDefaults.standard.set(data, forKey: activityKey) }
        if let data = try? JSONEncoder().encode(delays) { UserDefaults.standard.set(data, forKey: delaysKey) }
    }

    func load() {
        if let data = UserDefaults.standard.data(forKey: projectsKey),
           let decoded = try? JSONDecoder().decode([Project].self, from: data) { projects = decoded }
        if let data = UserDefaults.standard.data(forKey: activityKey),
           let decoded = try? JSONDecoder().decode([ActivityRecord].self, from: data) { activityLog = decoded }
        if let data = UserDefaults.standard.data(forKey: delaysKey),
           let decoded = try? JSONDecoder().decode([DelayRecord].self, from: data) { delays = decoded }
    }

    // MARK: - Project CRUD
    func addProject(_ project: Project) {
        projects.append(project)
        log(.projectCreated, description: "Created project: \(project.name)", projectID: project.id)
        save()
    }

    func updateProject(_ project: Project) {
        if let idx = projects.firstIndex(where: { $0.id == project.id }) {
            projects[idx] = project
            save()
        }
    }

    func deleteProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        delays.removeAll { $0.projectID == project.id }
        save()
    }

    // MARK: - Stage CRUD
    func addStage(_ stage: Stage, to projectID: UUID) {
        guard let idx = projects.firstIndex(where: { $0.id == projectID }) else { return }
        projects[idx].stages.append(stage)
        log(.stageAdded, description: "Added stage: \(stage.name)", projectID: projectID)
        save()
    }

    func updateStage(_ stage: Stage, in projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }),
              let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == stage.id }) else { return }
        projects[pIdx].stages[sIdx] = stage
        save()
    }

    func deleteStage(_ stage: Stage, from projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }) else { return }
        projects[pIdx].stages.removeAll { $0.id == stage.id }
        save()
    }

    func completeStage(_ stageID: UUID, in projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }),
              let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == stageID }) else { return }
        let stageName = projects[pIdx].stages[sIdx].name
        projects[pIdx].stages[sIdx].status = .done
        projects[pIdx].stages[sIdx].actualDuration = max(1, projects[pIdx].stages[sIdx].delayDays + projects[pIdx].stages[sIdx].plannedDuration)
        log(.stageCompleted, description: "Completed stage: \(stageName)", projectID: projectID)
        // Start next stage if available
        autoAdvanceNextStage(in: projectID)
        save()
    }

    private func autoAdvanceNextStage(in projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }) else { return }
        let stages = projects[pIdx].stages.sorted { $0.order < $1.order }
        if let nextPlanned = stages.first(where: { $0.status == .planned }),
           let nIdx = projects[pIdx].stages.firstIndex(where: { $0.id == nextPlanned.id }) {
            projects[pIdx].stages[nIdx].status = .inProgress
            projects[pIdx].stages[nIdx].startDate = Date()
        }
    }

    // MARK: - Task CRUD
    func addTask(_ task: TaskItem) {
        guard let pIdx = projects.firstIndex(where: { $0.id == task.projectID }),
              let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == task.stageID }) else { return }
        projects[pIdx].stages[sIdx].tasks.append(task)
        save()
    }

    func toggleTask(_ taskID: UUID, stageID: UUID, projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }),
              let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == stageID }),
              let tIdx = projects[pIdx].stages[sIdx].tasks.firstIndex(where: { $0.id == taskID }) else { return }
        projects[pIdx].stages[sIdx].tasks[tIdx].isCompleted.toggle()
        if projects[pIdx].stages[sIdx].tasks[tIdx].isCompleted {
            let name = projects[pIdx].stages[sIdx].tasks[tIdx].name
            log(.taskCompleted, description: "Completed task: \(name)", projectID: projectID)
        }
        save()
    }

    func deleteTask(_ taskID: UUID, stageID: UUID, projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }),
              let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == stageID }) else { return }
        projects[pIdx].stages[sIdx].tasks.removeAll { $0.id == taskID }
        save()
    }

    // MARK: - Delays
    func addDelay(_ delay: DelayRecord) {
        delays.append(delay)
        // Mark stage as delayed
        if let pIdx = projects.firstIndex(where: { $0.id == delay.projectID }),
           let sIdx = projects[pIdx].stages.firstIndex(where: { $0.id == delay.stageID }) {
            projects[pIdx].stages[sIdx].status = .delayed
        }
        log(.delayRecorded, description: "Delay on: \(delay.stageName) (\(delay.delayDays)d)", projectID: delay.projectID)
        save()
    }

    func resolveDelay(_ delayID: UUID) {
        if let idx = delays.firstIndex(where: { $0.id == delayID }) {
            delays[idx].resolved = true
            save()
        }
    }

    func deleteDelay(_ delayID: UUID) {
        delays.removeAll { $0.id == delayID }
        save()
    }

    // MARK: - Auto-Adjust
    func autoAdjustTimeline(for projectID: UUID) {
        guard let pIdx = projects.firstIndex(where: { $0.id == projectID }) else { return }
        var stages = projects[pIdx].stages.sorted { $0.order < $1.order }
        var cursor = projects[pIdx].startDate

        for i in 0..<stages.count {
            if stages[i].status != .done {
                stages[i].startDate = cursor
            }
            let dur = stages[i].status == .done
                ? (stages[i].actualDuration ?? stages[i].plannedDuration)
                : stages[i].plannedDuration
            cursor = Calendar.current.date(byAdding: .day, value: dur, to: stages[i].startDate) ?? cursor
        }
        projects[pIdx].stages = stages
        log(.autoAdjusted, description: "Auto-adjusted timeline for \(projects[pIdx].name)", projectID: projectID)
        save()
    }

    // MARK: - All Tasks
    var allTasks: [TaskItem] {
        projects.flatMap { $0.stages.flatMap { $0.tasks } }
    }

    var activeDelays: [DelayRecord] {
        delays.filter { !$0.resolved }
    }

    // MARK: - Stats
    var totalProjects: Int { projects.count }
    var activeProjects: Int { projects.filter { !$0.stages.isEmpty && $0.progress < 1.0 }.count }
    var delayCount: Int { activeDelays.count }

    var nextStage: (project: Project, stage: Stage)? {
        for project in projects {
            if let stage = project.stages.sorted(by: { $0.order < $1.order }).first(where: { $0.status == .inProgress }) {
                return (project, stage)
            }
        }
        return nil
    }

    // MARK: - Activity Log
    private func log(_ type: ActivityType, description: String, projectID: UUID? = nil) {
        let record = ActivityRecord(type: type, description: description, projectID: projectID)
        activityLog.insert(record, at: 0)
        if activityLog.count > 200 { activityLog = Array(activityLog.prefix(200)) }
    }

    // MARK: - Demo Data
    func loadDemoData() {
        guard projects.isEmpty else { return }

        let startDate = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date()

        var p = Project(name: "Kitchen Renovation", description: "Full kitchen remodel with new cabinets and countertops", startDate: startDate)

        var s1 = Stage(name: "Demolition", plannedDuration: 5, status: .done, startDate: startDate, order: 0)
        s1.actualDuration = 6
        s1.tasks = [
            TaskItem(name: "Remove old cabinets", isCompleted: true, stageID: s1.id, projectID: p.id),
            TaskItem(name: "Remove flooring", isCompleted: true, stageID: s1.id, projectID: p.id),
            TaskItem(name: "Disconnect plumbing", isCompleted: true, stageID: s1.id, projectID: p.id)
        ]

        let s2Start = Calendar.current.date(byAdding: .day, value: 6, to: startDate) ?? Date()
        var s2 = Stage(name: "Plumbing", plannedDuration: 7, status: .inProgress, startDate: s2Start, order: 1)
        s2.tasks = [
            TaskItem(name: "Install new pipes", isCompleted: true, stageID: s2.id, projectID: p.id),
            TaskItem(name: "Connect sink supply lines", isCompleted: false, stageID: s2.id, projectID: p.id),
            TaskItem(name: "Test for leaks", isCompleted: false, stageID: s2.id, projectID: p.id)
        ]

        let s3Start = Calendar.current.date(byAdding: .day, value: 13, to: startDate) ?? Date()
        var s3 = Stage(name: "Electrical", plannedDuration: 5, status: .planned, startDate: s3Start, order: 2)
        s3.tasks = [
            TaskItem(name: "Install new outlets", isCompleted: false, stageID: s3.id, projectID: p.id),
            TaskItem(name: "Under-cabinet lighting", isCompleted: false, stageID: s3.id, projectID: p.id)
        ]

        let s4Start = Calendar.current.date(byAdding: .day, value: 18, to: startDate) ?? Date()
        let s4 = Stage(name: "Cabinets & Countertops", plannedDuration: 10, status: .planned, startDate: s4Start, order: 3)

        let s5Start = Calendar.current.date(byAdding: .day, value: 28, to: startDate) ?? Date()
        let s5 = Stage(name: "Flooring", plannedDuration: 4, status: .planned, startDate: s5Start, order: 4)

        let s6Start = Calendar.current.date(byAdding: .day, value: 32, to: startDate) ?? Date()
        let s6 = Stage(name: "Painting & Finishing", plannedDuration: 3, status: .planned, startDate: s6Start, order: 5)

        p.stages = [s1, s2, s3, s4, s5, s6]
        projects.append(p)

        // Second project
        let p2Start = Calendar.current.date(byAdding: .day, value: -3, to: Date()) ?? Date()
        var p2 = Project(name: "Bathroom Remodel", description: "Master bath update", startDate: p2Start, colorHex: "#3B82F6")
        let bs1 = Stage(name: "Design & Planning", plannedDuration: 3, status: .done, startDate: p2Start, order: 0)
        var bs2 = Stage(name: "Tile Work", plannedDuration: 8, status: .inProgress, startDate: Date(), order: 1)
        bs2.tasks = [TaskItem(name: "Install floor tiles", isCompleted: false, stageID: bs2.id, projectID: p2.id)]
        p2.stages = [bs1, bs2]
        projects.append(p2)

        // Add a delay record
        let delay = DelayRecord(stageID: s2.id, projectID: p.id, stageName: "Plumbing", delayDays: 2, reason: "Supplier delivered wrong pipe fittings. Had to reorder.", category: .materials)
        delays.append(delay)

        // Activity log
        activityLog = [
            ActivityRecord(type: .projectCreated, description: "Created project: Kitchen Renovation", projectID: p.id),
            ActivityRecord(type: .stageCompleted, description: "Completed stage: Demolition", projectID: p.id),
            ActivityRecord(type: .projectCreated, description: "Created project: Bathroom Remodel", projectID: p2.id),
            ActivityRecord(type: .delayRecorded, description: "Delay on: Plumbing (2d)", projectID: p.id),
            ActivityRecord(type: .taskCompleted, description: "Completed task: Install new pipes", projectID: p.id)
        ]

        save()
    }
}
