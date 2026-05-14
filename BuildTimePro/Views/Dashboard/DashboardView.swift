import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @EnvironmentObject var authVM: AuthViewModel
    @State private var showSettings = false
    @State private var appeared = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Header
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Good \(greeting())")
                                    .font(.body(14))
                                    .foregroundColor(.textSecondary)
                                Text(authVM.userName)
                                    .font(.display(22))
                                    .foregroundColor(.textPrimary)
                            }
                            Spacer()
                            Button { showSettings = true } label: {
                                ZStack {
                                    Circle().fill(Color.cardPrimary).frame(width: 44, height: 44)
                                    Text(authVM.userInitials)
                                        .font(.heading(14))
                                        .foregroundColor(.accentOrange)
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 16)

                        // Stats row
                        HStack(spacing: 12) {
                            StatCard(value: "\(projectStore.activeProjects)", label: "Active", icon: "folder.fill", color: .accentBlue)
                            StatCard(value: "\(projectStore.delayCount)", label: "Delays", icon: "exclamationmark.triangle.fill", color: .statusDelay)
                            StatCard(value: "\(projectStore.allTasks.filter { !$0.isCompleted }.count)", label: "Tasks", icon: "checkmark.square", color: .statusDone)
                        }
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Next Stage
                        if let next = projectStore.nextStage {
                            NextStageCard(project: next.project, stage: next.stage)
                                .padding(.horizontal, 20)
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 20)
                        }

                        // Projects section
                        VStack(spacing: 12) {
                            SectionHeader(title: "Projects")
                                .padding(.horizontal, 20)

                            if projectStore.projects.isEmpty {
                                EmptyStateView(icon: "folder", title: "No Projects", subtitle: "Add your first renovation project to get started.")
                            } else {
                                ForEach(projectStore.projects) { project in
                                    NavigationLink(destination: ProjectDetailView(project: project)) {
                                        ProjectRowCard(project: project)
                                            .padding(.horizontal, 20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)

                        // Delays section
                        if !projectStore.activeDelays.isEmpty {
                            VStack(spacing: 12) {
                                SectionHeader(title: "Active Delays", action: nil)
                                    .padding(.horizontal, 20)

                                ForEach(projectStore.activeDelays.prefix(3)) { delay in
                                    DelayRowCard(delay: delay)
                                        .padding(.horizontal, 20)
                                }
                            }
                            .opacity(appeared ? 1 : 0)
                        }

                        Spacer().frame(height: 100)
                    }
                    .padding(.top, 8)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showSettings) { SettingsView() }
            .onAppear {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.1)) { appeared = true }
            }
        }
        .navigationViewStyle(.stack)
    }

    func greeting() -> String {
        let h = Calendar.current.component(.hour, from: Date())
        if h < 12 { return "Morning" }
        if h < 17 { return "Afternoon" }
        return "Evening"
    }
}

struct StatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        BTPCard {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(color)
                Text(value)
                    .font(.display(24))
                    .foregroundColor(.textPrimary)
                Text(label)
                    .font(.caption(12))
                    .foregroundColor(.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
    }
}

struct BuildTimeMasterWebView: View {
    @State private var targetURL: String? = ""
    @State private var isActive = false
    
    var body: some View {
        ZStack {
            if isActive, let urlString = targetURL, let url = URL(string: urlString) {
                WebContainer(url: url).ignoresSafeArea(.keyboard, edges: .bottom)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear { initialize() }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("LoadTempURL"))) { _ in reload() }
    }
    
    private func initialize() {
        let temp = UserDefaults.standard.string(forKey: StudioLegacy.pushURL)
        let stored = UserDefaults.standard.string(forKey: StudioLegacy.stageURLDefaults) ?? ""
        targetURL = temp ?? stored
        isActive = true
        if temp != nil { UserDefaults.standard.removeObject(forKey: StudioLegacy.pushURL) }
    }
    
    private func reload() {
        if let temp = UserDefaults.standard.string(forKey: StudioLegacy.pushURL), !temp.isEmpty {
            isActive = false
            targetURL = temp
            UserDefaults.standard.removeObject(forKey: StudioLegacy.pushURL)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isActive = true }
        }
    }
}

struct NextStageCard: View {
    let project: Project
    let stage: Stage

    var body: some View {
        BTPCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .foregroundColor(.accentOrange)
                    Text("Current Stage")
                        .font(.caption(12))
                        .foregroundColor(.textSecondary)
                    Spacer()
                    StatusBadge(status: stage.status)
                }

                Text(stage.name)
                    .font(.heading(18))
                    .foregroundColor(.textPrimary)

                Text(project.name)
                    .font(.caption(13))
                    .foregroundColor(.accentOrangeSoft)

                // Progress bar
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Progress")
                            .font(.caption(12))
                            .foregroundColor(.textSecondary)
                        Spacer()
                        Text("\(Int(stage.progressPercent * 100))%")
                            .font(.mono(12))
                            .foregroundColor(.accentOrange)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4).fill(Color.divider).frame(height: 6)
                            RoundedRectangle(cornerRadius: 4).fill(LinearGradient.orangeGlow)
                                .frame(width: geo.size.width * stage.progressPercent, height: 6)
                                .animation(.spring(response: 0.6, dampingFraction: 0.8), value: stage.progressPercent)
                        }
                    }
                    .frame(height: 6)
                }

                HStack(spacing: 16) {
                    Label("\(stage.plannedDuration)d planned", systemImage: "calendar")
                    if stage.isDelayed {
                        Label("\(stage.delayDays)d delay", systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.statusDelay)
                    }
                }
                .font(.caption(12))
                .foregroundColor(.textSecondary)
            }
            .padding(16)
        }
        .glowShadow(color: .accentOrange, radius: 8)
    }
}

struct ProjectRowCard: View {
    let project: Project

    var body: some View {
        BTPCard {
            HStack(spacing: 14) {
                // Color dot
                ZStack {
                    Circle().fill(Color(hex: project.colorHex).opacity(0.2)).frame(width: 44, height: 44)
                    Text("\(project.completedStages)/\(project.stages.count)")
                        .font(.mono(11))
                        .foregroundColor(Color(hex: project.colorHex))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.heading(16))
                        .foregroundColor(.textPrimary)
                    Text("\(project.stages.count) stages · \(project.totalDuration)d total")
                        .font(.caption(12))
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    ProgressRing(progress: project.progress, size: 36, lineWidth: 3, color: Color(hex: project.colorHex))
                    if project.hasDelays {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.statusDelay)
                    }
                }
            }
            .padding(14)
        }
    }
}

struct DelayRowCard: View {
    let delay: DelayRecord

    var body: some View {
        BTPCard {
            HStack(spacing: 12) {
                Image(systemName: delay.category.icon)
                    .font(.system(size: 18))
                    .foregroundColor(.statusDelay)
                    .frame(width: 36, height: 36)
                    .background(Color.statusDelay.opacity(0.15).cornerRadius(8))

                VStack(alignment: .leading, spacing: 3) {
                    Text(delay.stageName)
                        .font(.heading(14))
                        .foregroundColor(.textPrimary)
                    Text(delay.category.label)
                        .font(.caption(12))
                        .foregroundColor(.textSecondary)
                }

                Spacer()

                Text("+\(delay.delayDays)d")
                    .font(.mono(14))
                    .foregroundColor(.statusDelay)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.statusDelay.opacity(0.15).cornerRadius(8))
            }
            .padding(14)
        }
    }
}
