import SwiftUI

// MARK: - Stage Detail
struct StageDetailView: View {
    @EnvironmentObject var projectStore: ProjectStore
    let stage: Stage
    let project: Project

    var currentStage: Stage {
        projectStore.projects.first(where: { $0.id == project.id })?.stages.first(where: { $0.id == stage.id }) ?? stage
    }

    @State private var showAddTask = false
    @State private var showAddDelay = false
    @State private var showComplete = false
    @State private var completedConfirm = false

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Stage header
                    BTPCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Text(currentStage.name)
                                    .font(.display(20))
                                    .foregroundColor(.textPrimary)
                                Spacer()
                                StatusBadge(status: currentStage.status)
                            }

                            // Progress bar
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Progress").font(.caption(12)).foregroundColor(.textSecondary)
                                    Spacer()
                                    Text("\(Int(currentStage.progressPercent * 100))%").font(.mono(12)).foregroundColor(.accentOrange)
                                }
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.divider).frame(height: 8)
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(LinearGradient.orangeGlow)
                                            .frame(width: g.size.width * currentStage.progressPercent, height: 8)
                                    }
                                }
                                .frame(height: 8)
                            }

                            // Dates grid
                            HStack(spacing: 0) {
                                InfoCell(label: "Start", value: currentStage.startDate.formatted(.dateTime.month().day()))
                                Divider().background(Color.divider).frame(height: 30)
                                InfoCell(label: "Planned End", value: currentStage.plannedEndDate.formatted(.dateTime.month().day()))
                                Divider().background(Color.divider).frame(height: 30)
                                InfoCell(label: "Duration", value: "\(currentStage.plannedDuration)d")
                                if currentStage.isDelayed {
                                    Divider().background(Color.divider).frame(height: 30)
                                    InfoCell(label: "Delay", value: "+\(currentStage.delayDays)d", color: .statusDelay)
                                }
                            }
                        }
                        .padding(16)
                    }
                    .padding(.horizontal, 20)

                    // Actions
                    HStack(spacing: 10) {
                        if currentStage.status != .done {
                            Button { showComplete = true } label: {
                                Label("Complete", systemImage: "checkmark.circle.fill")
                                    .font(.caption(13)).foregroundColor(.statusDone)
                                    .padding(.horizontal, 14).padding(.vertical, 10)
                                    .background(Color.statusDone.opacity(0.15).cornerRadius(10))
                            }
                        }
                        Button { showAddDelay = true } label: {
                            Label("Log Delay", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption(13)).foregroundColor(.statusDelay)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Color.statusDelay.opacity(0.15).cornerRadius(10))
                        }
                        Button { showAddTask = true } label: {
                            Label("Add Task", systemImage: "plus")
                                .font(.caption(13)).foregroundColor(.accentOrange)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(Color.accentOrange.opacity(0.15).cornerRadius(10))
                        }
                    }
                    .padding(.horizontal, 20)

                    // Tasks
                    VStack(spacing: 10) {
                        SectionHeader(title: "Tasks (\(currentStage.tasks.count))")
                            .padding(.horizontal, 20)

                        if currentStage.tasks.isEmpty {
                            EmptyStateView(icon: "checkmark.square", title: "No Tasks", subtitle: "Add tasks to break down this stage.")
                        } else {
                            ForEach(currentStage.tasks) { task in
                                TaskRowCard(task: task, stageID: currentStage.id, projectID: project.id)
                                    .padding(.horizontal, 20)
                            }
                        }
                    }

                    Spacer().frame(height: 100)
                }
                .padding(.top, 16)
            }
        }
        .navigationTitle(currentStage.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddTask) { AddTaskView(stage: currentStage, project: project) }
        .sheet(isPresented: $showAddDelay) { AddDelayView(stage: currentStage, project: project) }
        .alert("Complete Stage?", isPresented: $showComplete) {
            Button("Complete") {
                projectStore.completeStage(currentStage.id, in: project.id)
                completedConfirm = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Mark '\(currentStage.name)' as completed? The next stage will automatically start.")
        }
        .alert("Stage Completed! 🎉", isPresented: $completedConfirm) {
            Button("Great!") {}
        }
    }
}

struct InfoCell: View {
    let label: String
    let value: String
    var color: Color = .textPrimary

    var body: some View {
        VStack(spacing: 3) {
            Text(label).font(.caption(10)).foregroundColor(.textInactive)
            Text(value).font(.heading(13)).foregroundColor(color)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Add Stage
struct AddStageView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    let project: Project

    @State private var name = ""
    @State private var duration = ""
    @State private var startDate = Date()
    @State private var selectedDependencies: Set<UUID> = []
    @State private var showError = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        BTPTextField(placeholder: "Stage Name *", text: $name, icon: "list.bullet")
                            .padding(.horizontal, 20)

                        // Duration stepper
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Planned Duration").font(.caption(13)).foregroundColor(.textSecondary)
                            HStack {
                                BTPTextField(placeholder: "Number of days *", text: $duration, icon: "clock")
                                    .keyboardType(.numberPad)
                            }
                        }
                        .padding(.horizontal, 20)

                        // Start date
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Start Date").font(.caption(13)).foregroundColor(.textSecondary)
                            DatePicker("", selection: $startDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .colorScheme(.dark)
                                .padding(.horizontal, 16).frame(height: 52)
                                .background(Color.cardPrimary.cornerRadius(12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
                        }
                        .padding(.horizontal, 20)

                        // Dependencies
                        if !project.stages.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Dependencies (optional)").font(.caption(13)).foregroundColor(.textSecondary)
                                ForEach(project.stages) { s in
                                    Button {
                                        if selectedDependencies.contains(s.id) { selectedDependencies.remove(s.id) }
                                        else { selectedDependencies.insert(s.id) }
                                    } label: {
                                        HStack {
                                            Image(systemName: selectedDependencies.contains(s.id) ? "checkmark.square.fill" : "square")
                                                .foregroundColor(selectedDependencies.contains(s.id) ? .accentOrange : .textInactive)
                                            Text(s.name).font(.body(14)).foregroundColor(.textPrimary)
                                            Spacer()
                                        }
                                        .padding(12)
                                        .background(Color.cardPrimary.cornerRadius(10))
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }

                        if showError {
                            Text("Stage name and duration are required.")
                                .font(.caption(13)).foregroundColor(.statusDelay)
                                .padding(.horizontal, 20)
                        }

                        PrimaryButton("Add Stage", icon: "plus") {
                            guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
                                  let dur = Int(duration), dur > 0 else {
                                withAnimation { showError = true }
                                return
                            }
                            var stage = Stage(
                                name: name.trimmingCharacters(in: .whitespaces),
                                plannedDuration: dur,
                                startDate: startDate,
                                dependencyIDs: Array(selectedDependencies),
                                order: project.stages.count
                            )
                            projectStore.addStage(stage, to: project.id)
                            dismiss.wrappedValue.dismiss()
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("New Stage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
                }
            }
        }
    }
}

// MARK: - Task Row
struct TaskRowCard: View {
    @EnvironmentObject var projectStore: ProjectStore
    let task: TaskItem
    let stageID: UUID
    let projectID: UUID

    var body: some View {
        BTPCard {
            HStack(spacing: 12) {
                Button { projectStore.toggleTask(task.id, stageID: stageID, projectID: projectID) } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 22))
                        .foregroundColor(task.isCompleted ? .statusDone : .textInactive)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.name)
                        .font(.body(15))
                        .foregroundColor(task.isCompleted ? .textInactive : .textPrimary)
                        .strikethrough(task.isCompleted)
                    if let due = task.dueDate {
                        Text(due, style: .date).font(.caption(11)).foregroundColor(.textInactive)
                    }
                }

                Spacer()

                Circle().fill(task.priority.color).frame(width: 8, height: 8)
            }
            .padding(14)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: task.isCompleted)
        }
    }
}

// MARK: - Add Task
struct AddTaskView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    let stage: Stage
    let project: Project

    @State private var name = ""
    @State private var priority: TaskPriority = .medium
    @State private var hasDueDate = false
    @State private var dueDate = Date()
    @State private var showError = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 20) {
                    BTPTextField(placeholder: "Task name *", text: $name, icon: "checkmark.square")
                        .padding(.horizontal, 20)

                    // Priority
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Priority").font(.caption(13)).foregroundColor(.textSecondary)
                        HStack(spacing: 10) {
                            ForEach(TaskPriority.allCases, id: \.self) { p in
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { priority = p }
                                } label: {
                                    Text(p.label)
                                        .font(.caption(13))
                                        .foregroundColor(priority == p ? .white : .textSecondary)
                                        .padding(.horizontal, 16).padding(.vertical, 8)
                                        .background((priority == p ? p.color : Color.cardPrimary).cornerRadius(8))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)

                    // Due date
                    Toggle(isOn: $hasDueDate) {
                        Text("Set Due Date").font(.body(15)).foregroundColor(.textPrimary)
                    }
                    .toggleStyle(SwitchToggleStyle(tint: .accentOrange))
                    .padding(.horizontal, 20)

                    if hasDueDate {
                        DatePicker("", selection: $dueDate, displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .colorScheme(.dark)
                            .padding(.horizontal, 20)
                    }

                    if showError {
                        Text("Task name is required.").font(.caption(13)).foregroundColor(.statusDelay).padding(.horizontal, 20)
                    }

                    PrimaryButton("Add Task", icon: "plus") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
                            withAnimation { showError = true }
                            return
                        }
                        let task = TaskItem(
                            name: name.trimmingCharacters(in: .whitespaces),
                            dueDate: hasDueDate ? dueDate : nil,
                            priority: priority,
                            stageID: stage.id,
                            projectID: project.id
                        )
                        projectStore.addTask(task)
                        dismiss.wrappedValue.dismiss()
                    }
                    .padding(.horizontal, 20)
                    Spacer()
                }
                .padding(.top, 20)
            }
            .navigationTitle("New Task")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
                }
            }
        }
    }
}
