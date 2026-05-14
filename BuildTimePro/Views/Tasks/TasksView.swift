import SwiftUI

struct TasksView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @State private var filter: TaskFilter = .all
    @State private var searchText = ""

    enum TaskFilter: String, CaseIterable {
        case all = "All"
        case pending = "Pending"
        case completed = "Completed"
        case high = "High Priority"
    }

    var filteredTasks: [TaskItem] {
        var tasks = projectStore.allTasks
        if !searchText.isEmpty {
            tasks = tasks.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
        switch filter {
        case .all: return tasks
        case .pending: return tasks.filter { !$0.isCompleted }
        case .completed: return tasks.filter { $0.isCompleted }
        case .high: return tasks.filter { $0.priority == .high }
        }
    }

    func projectName(for task: TaskItem) -> String {
        projectStore.projects.first(where: { $0.id == task.projectID })?.name ?? "—"
    }

    func stageName(for task: TaskItem) -> String {
        projectStore.projects
            .first(where: { $0.id == task.projectID })?
            .stages.first(where: { $0.id == task.stageID })?.name ?? "—"
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack {
                        Text("Tasks")
                            .font(.display(24))
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Text("\(filteredTasks.filter { !$0.isCompleted }.count) pending")
                            .font(.caption(12))
                            .foregroundColor(.textInactive)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    BTPTextField(placeholder: "Search tasks...", text: $searchText, icon: "magnifyingglass")
                        .padding(.horizontal, 20)
                        .padding(.bottom, 10)

                    // Filter chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(TaskFilter.allCases, id: \.self) { f in
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { filter = f }
                                } label: {
                                    Text(f.rawValue)
                                        .font(.caption(12))
                                        .foregroundColor(filter == f ? .white : .textSecondary)
                                        .padding(.horizontal, 14).padding(.vertical, 7)
                                        .background(
                                            (filter == f ? Color.accentOrange : Color.cardPrimary)
                                                .cornerRadius(20)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .padding(.bottom, 12)

                    if filteredTasks.isEmpty {
                        EmptyStateView(icon: "checkmark.square", title: "No Tasks", subtitle: "All caught up! Add tasks to your project stages.")
                            .frame(maxHeight: .infinity)
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 10) {
                                ForEach(filteredTasks) { task in
                                    FullTaskCard(task: task, projectName: projectName(for: task), stageName: stageName(for: task))
                                        .padding(.horizontal, 20)
                                }
                            }
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
    }
}

struct FullTaskCard: View {
    @EnvironmentObject var projectStore: ProjectStore
    let task: TaskItem
    let projectName: String
    let stageName: String

    var body: some View {
        BTPCard {
            HStack(spacing: 12) {
                Button {
                    projectStore.toggleTask(task.id, stageID: task.stageID, projectID: task.projectID)
                } label: {
                    Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24))
                        .foregroundColor(task.isCompleted ? .statusDone : .textInactive)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(task.name)
                        .font(.body(15))
                        .foregroundColor(task.isCompleted ? .textInactive : .textPrimary)
                        .strikethrough(task.isCompleted)

                    HStack(spacing: 6) {
                        Text(projectName).font(.caption(11)).foregroundColor(.accentOrangeSoft)
                        Text("·").foregroundColor(.textInactive)
                        Text(stageName).font(.caption(11)).foregroundColor(.textInactive)
                    }

                    if let due = task.dueDate {
                        Label(due.formatted(.dateTime.month().day()), systemImage: "calendar")
                            .font(.caption(11))
                            .foregroundColor(due < Date() && !task.isCompleted ? .statusDelay : .textInactive)
                    }
                }

                Spacer()

                HStack(spacing: 6) {
                    Circle().fill(task.priority.color).frame(width: 8, height: 8)
                    Text(task.priority.label)
                        .font(.caption(10))
                        .foregroundColor(task.priority.color)
                }
            }
            .padding(14)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: task.isCompleted)
    }
}
