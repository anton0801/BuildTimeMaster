import SwiftUI
import WebKit

struct ReportsView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @State private var selectedTab: ReportTab = .overview
    @State private var showExport = false
    @State private var showActivity = false

    enum ReportTab: String, CaseIterable {
        case overview = "Overview"
        case delays = "Delays"
        case comparison = "Plan vs Fact"
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Reports")
                            .font(.display(24))
                            .foregroundColor(.textPrimary)
                        Spacer()
                        HStack(spacing: 10) {
                            Button { showActivity = true } label: {
                                Image(systemName: "clock.arrow.circlepath")
                                    .font(.system(size: 18))
                                    .foregroundColor(.accentBlueSoft)
                                    .frame(width: 40, height: 40)
                                    .background(Color.accentBlue.opacity(0.15).cornerRadius(10))
                            }
                            Button { showExport = true } label: {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 18))
                                    .foregroundColor(.accentOrange)
                                    .frame(width: 40, height: 40)
                                    .background(Color.accentOrange.opacity(0.15).cornerRadius(10))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    // Tab selector
                    HStack(spacing: 0) {
                        ForEach(ReportTab.allCases, id: \.self) { tab in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedTab = tab }
                            } label: {
                                VStack(spacing: 6) {
                                    Text(tab.rawValue)
                                        .font(.caption(13))
                                        .foregroundColor(selectedTab == tab ? .accentOrange : .textInactive)
                                    Rectangle()
                                        .fill(selectedTab == tab ? Color.accentOrange : Color.clear)
                                        .frame(height: 2)
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 4)

                    Divider().background(Color.divider)

                    ScrollView(showsIndicators: false) {
                        switch selectedTab {
                        case .overview: OverviewReportView()
                        case .delays: DelaysReportView()
                        case .comparison: ComparisonReportView()
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showExport) { ExportView() }
            .sheet(isPresented: $showActivity) { ActivityHistoryView() }
        }
        .navigationViewStyle(.stack)
    }
}

// MARK: - Overview
struct OverviewReportView: View {
    @EnvironmentObject var projectStore: ProjectStore

    var totalTasks: Int { projectStore.allTasks.count }
    var completedTasks: Int { projectStore.allTasks.filter { $0.isCompleted }.count }
    var taskCompletionRate: Double { totalTasks > 0 ? Double(completedTasks) / Double(totalTasks) : 0 }

    var totalStages: Int { projectStore.projects.flatMap { $0.stages }.count }
    var completedStages: Int { projectStore.projects.flatMap { $0.stages }.filter { $0.status == .done }.count }
    var stageCompletionRate: Double { totalStages > 0 ? Double(completedStages) / Double(totalStages) : 0 }

    var avgProgress: Double {
        guard !projectStore.projects.isEmpty else { return 0 }
        return projectStore.projects.map { $0.progress }.reduce(0, +) / Double(projectStore.projects.count)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Summary cards
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ReportMetricCard(title: "Total Projects", value: "\(projectStore.totalProjects)", icon: "folder.fill", color: .accentBlue)
                ReportMetricCard(title: "Active", value: "\(projectStore.activeProjects)", icon: "arrow.triangle.2.circlepath", color: .accentOrange)
                ReportMetricCard(title: "Total Delays", value: "\(projectStore.delays.count)", icon: "exclamationmark.triangle.fill", color: .statusDelay)
                ReportMetricCard(title: "Total Tasks", value: "\(totalTasks)", icon: "checkmark.square", color: .statusDone)
            }
            .padding(.horizontal, 20)

            // Progress rings
            BTPCard {
                VStack(spacing: 16) {
                    Text("Completion Rates")
                        .font(.heading(16))
                        .foregroundColor(.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 0) {
                        RingMetric(label: "Tasks", value: taskCompletionRate, color: .statusDone, display: "\(completedTasks)/\(totalTasks)")
                        RingMetric(label: "Stages", value: stageCompletionRate, color: .accentBlue, display: "\(completedStages)/\(totalStages)")
                        RingMetric(label: "Avg Progress", value: avgProgress, color: .accentOrange, display: "\(Int(avgProgress * 100))%")
                    }
                }
                .padding(16)
            }
            .padding(.horizontal, 20)

            // Per-project bars
            if !projectStore.projects.isEmpty {
                BTPCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Project Progress")
                            .font(.heading(16))
                            .foregroundColor(.textPrimary)

                        ForEach(projectStore.projects) { p in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(p.name).font(.body(13)).foregroundColor(.textSecondary)
                                    Spacer()
                                    Text("\(Int(p.progress * 100))%").font(.mono(12)).foregroundColor(Color(hex: p.colorHex))
                                }
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.divider).frame(height: 8)
                                        RoundedRectangle(cornerRadius: 4).fill(Color(hex: p.colorHex))
                                            .frame(width: g.size.width * p.progress, height: 8)
                                            .animation(.spring(response: 0.7, dampingFraction: 0.8), value: p.progress)
                                    }
                                }
                                .frame(height: 8)
                            }
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal, 20)
            }

            Spacer().frame(height: 100)
        }
        .padding(.top, 16)
    }
}

struct WebContainer: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> WebCoordinator { WebCoordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let webView = buildWebView(coordinator: context.coordinator)
        context.coordinator.webView = webView
        context.coordinator.loadURL(url, in: webView)
        Task { await context.coordinator.loadCookies(in: webView) }
        return webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    private func buildWebView(coordinator: WebCoordinator) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.processPool = WKProcessPool()
        let preferences = WKPreferences()
        preferences.javaScriptEnabled = true
        preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.preferences = preferences
        let contentController = WKUserContentController()
        let script = WKUserScript(
            source: """
            (function() {
                const meta = document.createElement('meta');
                meta.name = 'viewport';
                meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
                document.head.appendChild(meta);
                const style = document.createElement('style');
                style.textContent = `body{touch-action:pan-x pan-y;-webkit-user-select:none;}input,textarea{font-size:16px!important;}`;
                document.head.appendChild(style);
                document.addEventListener('gesturestart', e => e.preventDefault());
                document.addEventListener('gesturechange', e => e.preventDefault());
            })();
            """,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: false
        )
        contentController.addUserScript(script)
        configuration.userContentController = contentController
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        let pagePreferences = WKWebpagePreferences()
        pagePreferences.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = pagePreferences
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.minimumZoomScale = 1.0
        webView.scrollView.maximumZoomScale = 1.0
        webView.scrollView.bounces = false
        webView.scrollView.bouncesZoom = false
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.navigationDelegate = coordinator
        webView.uiDelegate = coordinator
        return webView
    }
}


struct RingMetric: View {
    let label: String
    let value: Double
    let color: Color
    let display: String

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                ProgressRing(progress: value, size: 64, lineWidth: 5, color: color)
                Text(display)
                    .font(.mono(10))
                    .foregroundColor(.textPrimary)
                    .multilineTextAlignment(.center)
            }
            Text(label).font(.caption(11)).foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ReportMetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        BTPCard {
            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(color)
                Text(value).font(.display(26)).foregroundColor(.textPrimary)
                Text(title).font(.caption(12)).foregroundColor(.textSecondary)
            }
            .padding(14)
        }
    }
}

// MARK: - Delays Report
struct DelaysReportView: View {
    @EnvironmentObject var projectStore: ProjectStore

    var byCategory: [(DelayCategory, Int)] {
        let allCats = DelayCategory.allCases
        return allCats.map { cat in
            (cat, projectStore.delays.filter { $0.category == cat }.count)
        }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
    }

    var totalDelayDays: Int { projectStore.delays.map { $0.delayDays }.reduce(0, +) }
    var resolvedCount: Int { projectStore.delays.filter { $0.resolved }.count }

    var body: some View {
        VStack(spacing: 16) {
            // Summary
            HStack(spacing: 12) {
                StatCard(value: "\(projectStore.delays.count)", label: "Total Delays", icon: "exclamationmark.triangle.fill", color: .statusDelay)
                StatCard(value: "\(totalDelayDays)d", label: "Days Lost", icon: "clock.badge.exclamationmark", color: .statusDelay)
                StatCard(value: "\(resolvedCount)", label: "Resolved", icon: "checkmark.circle.fill", color: .statusDone)
            }
            .padding(.horizontal, 20)

            // Category breakdown
            if !byCategory.isEmpty {
                BTPCard {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("By Category")
                            .font(.heading(16))
                            .foregroundColor(.textPrimary)

                        let maxVal = byCategory.map { $0.1 }.max() ?? 1
                        ForEach(byCategory, id: \.0) { (cat, count) in
                            HStack(spacing: 12) {
                                Image(systemName: cat.icon)
                                    .foregroundColor(.statusDelay)
                                    .font(.system(size: 14))
                                    .frame(width: 20)
                                Text(cat.label)
                                    .font(.body(13))
                                    .foregroundColor(.textSecondary)
                                    .frame(width: 90, alignment: .leading)
                                GeometryReader { g in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 4).fill(Color.divider).frame(height: 8)
                                        RoundedRectangle(cornerRadius: 4).fill(Color.statusDelay)
                                            .frame(width: g.size.width * Double(count) / Double(maxVal), height: 8)
                                    }
                                }
                                .frame(height: 8)
                                Text("\(count)").font(.mono(12)).foregroundColor(.statusDelay).frame(width: 20)
                            }
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal, 20)
            }

            // All delays list
            if !projectStore.delays.isEmpty {
                VStack(spacing: 10) {
                    SectionHeader(title: "All Delays").padding(.horizontal, 20)
                    ForEach(projectStore.delays) { delay in
                        NavigationLink(destination: DelayDetailView(delay: delay)) {
                            DelayRowCard(delay: delay).padding(.horizontal, 20)
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                EmptyStateView(icon: "checkmark.circle", title: "No Delays", subtitle: "No delays have been recorded yet. Great job!")
            }

            Spacer().frame(height: 100)
        }
        .padding(.top, 16)
    }
}

// MARK: - Comparison
struct ComparisonReportView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @State private var selectedProjectID: UUID? = nil

    var selectedProject: Project? {
        if let id = selectedProjectID { return projectStore.projects.first(where: { $0.id == id }) }
        return projectStore.projects.first
    }

    var body: some View {
        VStack(spacing: 16) {
            // Project picker
            if !projectStore.projects.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(projectStore.projects) { p in
                            Button {
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedProjectID = p.id }
                            } label: {
                                Text(p.name)
                                    .font(.caption(13))
                                    .foregroundColor(selectedProject?.id == p.id ? .white : .textSecondary)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background((selectedProject?.id == p.id ? Color.accentOrange : Color.cardPrimary).cornerRadius(20))
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }

            if let project = selectedProject {
                ComparisonChart(project: project)
                    .padding(.horizontal, 20)

                // Stage details
                BTPCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Stage Analysis").font(.heading(16)).foregroundColor(.textPrimary)
                            Spacer()
                        }

                        // Legend
                        HStack(spacing: 16) {
                            LegendItem(color: .accentBlue, label: "Planned")
                            LegendItem(color: .accentOrange, label: "Actual")
                            LegendItem(color: .statusDelay, label: "Deviation")
                        }

                        ForEach(project.stages.sorted(by: { $0.order < $1.order })) { stage in
                            StageComparisonRow(stage: stage)
                        }
                    }
                    .padding(16)
                }
                .padding(.horizontal, 20)
            } else {
                EmptyStateView(icon: "chart.bar", title: "No Projects", subtitle: "Create projects to see plan vs actual comparison.")
            }

            Spacer().frame(height: 100)
        }
        .padding(.top, 16)
    }
}

struct ComparisonChart: View {
    let project: Project

    var plannedTotal: Int { project.totalDuration }
    var actualTotal: Int {
        let done = project.stages.filter { $0.status == .done }.map { $0.actualDuration ?? $0.plannedDuration }.reduce(0, +)
        let remaining = project.stages.filter { $0.status != .done }.map { $0.plannedDuration }.reduce(0, +)
        return done + remaining
    }
    var deviation: Int { actualTotal - plannedTotal }

    var body: some View {
        BTPCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Plan vs Actual").font(.heading(16)).foregroundColor(.textPrimary)

                HStack(spacing: 12) {
                    GeometryReader { g in
                        VStack(spacing: 8) {
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6).fill(Color.divider).frame(height: 28)
                                RoundedRectangle(cornerRadius: 6).fill(LinearGradient.blueGlow)
                                    .frame(width: g.size.width * 0.9, height: 28)
                            }
                            HStack {
                                Text("Planned").font(.caption(11)).foregroundColor(.accentBlueSoft)
                                Spacer()
                                Text("\(plannedTotal)d").font(.mono(12)).foregroundColor(.accentBlueSoft)
                            }
                        }

                        VStack(spacing: 8) {
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 6).fill(Color.divider).frame(height: 28)
                                let fraction = plannedTotal > 0 ? min(Double(actualTotal) / Double(plannedTotal) * 0.9, 1.0) : 0.9
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(deviation > 0 ? LinearGradient(colors: [.statusDelay, .statusDelay.opacity(0.7)], startPoint: .leading, endPoint: .trailing) : LinearGradient.orangeGlow)
                                    .frame(width: g.size.width * fraction, height: 28)
                            }
                            HStack {
                                Text("Actual").font(.caption(11)).foregroundColor(.accentOrangeSoft)
                                Spacer()
                                Text("\(actualTotal)d").font(.mono(12)).foregroundColor(.accentOrangeSoft)
                            }
                        }
                        .offset(y: 50)
                    }
                    .frame(height: 100)
                }

                HStack {
                    Text("Deviation").font(.body(14)).foregroundColor(.textSecondary)
                    Spacer()
                    Text(deviation == 0 ? "On Track" : deviation > 0 ? "+\(deviation)d over" : "\(abs(deviation))d ahead")
                        .font(.heading(14))
                        .foregroundColor(deviation == 0 ? .statusDone : deviation > 0 ? .statusDelay : .statusDone)
                }
                .padding(.top, 8)
            }
            .padding(16)
        }
    }
}

struct StageComparisonRow: View {
    let stage: Stage

    var planned: Int { stage.plannedDuration }
    var actual: Int? { stage.actualDuration }
    var deviation: Int? { actual.map { $0 - planned } }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(stage.status.color).frame(width: 3, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(stage.name).font(.body(13)).foregroundColor(.textPrimary)
                HStack(spacing: 8) {
                    Text("Plan: \(planned)d").font(.caption(11)).foregroundColor(.accentBlueSoft)
                    if let act = actual {
                        Text("Actual: \(act)d").font(.caption(11)).foregroundColor(.accentOrangeSoft)
                    } else {
                        Text("Actual: —").font(.caption(11)).foregroundColor(.textInactive)
                    }
                }
            }
            Spacer()
            if let dev = deviation {
                Text(dev == 0 ? "On Time" : dev > 0 ? "+\(dev)d" : "\(dev)d")
                    .font(.mono(11))
                    .foregroundColor(dev == 0 ? .statusDone : dev > 0 ? .statusDelay : .statusDone)
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .background((dev == 0 ? Color.statusDone : dev > 0 ? Color.statusDelay : Color.statusDone).opacity(0.15).cornerRadius(6))
            } else {
                StatusBadge(status: stage.status)
            }
        }
    }
}

// MARK: - Export
struct ExportView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    @State private var exportFormat: ExportFormat = .summary
    @State private var selectedProjectID: UUID? = nil
    @State private var exported = false
    @State private var exportedContent = ""

    enum ExportFormat: String, CaseIterable {
        case summary = "Summary Report"
        case csv = "CSV Data"
        case detailed = "Detailed Report"
    }

    var selectedProject: Project? {
        guard let id = selectedProjectID else { return nil }
        return projectStore.projects.first(where: { $0.id == id })
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        // Format picker
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Export Format").font(.caption(13)).foregroundColor(.textSecondary)
                            ForEach(ExportFormat.allCases, id: \.self) { fmt in
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { exportFormat = fmt }
                                } label: {
                                    HStack {
                                        Image(systemName: exportFormat == fmt ? "checkmark.circle.fill" : "circle")
                                            .foregroundColor(exportFormat == fmt ? .accentOrange : .textInactive)
                                        Text(fmt.rawValue).font(.body(15)).foregroundColor(.textPrimary)
                                        Spacer()
                                    }
                                    .padding(14)
                                    .background((exportFormat == fmt ? Color.accentOrange.opacity(0.1) : Color.cardPrimary).cornerRadius(12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(exportFormat == fmt ? Color.accentOrange : Color.divider, lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // Project selector
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Project (optional — all if none selected)").font(.caption(13)).foregroundColor(.textSecondary)
                            ForEach(projectStore.projects) { p in
                                Button {
                                    withAnimation { selectedProjectID = selectedProjectID == p.id ? nil : p.id }
                                } label: {
                                    HStack {
                                        Circle().fill(Color(hex: p.colorHex)).frame(width: 8, height: 8)
                                        Text(p.name).font(.body(14)).foregroundColor(.textPrimary)
                                        Spacer()
                                        if selectedProjectID == p.id {
                                            Image(systemName: "checkmark").foregroundColor(.accentOrange)
                                        }
                                    }
                                    .padding(12)
                                    .background(Color.cardPrimary.cornerRadius(10))
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // Preview
                        if exported {
                            BTPCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Image(systemName: "doc.text").foregroundColor(.statusDone)
                                        Text("Export Ready").font(.heading(14)).foregroundColor(.statusDone)
                                        Spacer()
                                    }
                                    ScrollView {
                                        Text(exportedContent)
                                            .font(.mono(11))
                                            .foregroundColor(.textSecondary)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                    }
                                    .frame(height: 200)
                                }
                                .padding(14)
                            }
                            .padding(.horizontal, 20)

                            // Share button
                            Button {
                                let av = UIActivityViewController(activityItems: [exportedContent], applicationActivities: nil)
                                UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                                    .first?.windows.first?.rootViewController?.present(av, animated: true)
                            } label: {
                                Label("Share / Save", systemImage: "square.and.arrow.up")
                                    .font(.heading(15))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(Color.accentBlue.cornerRadius(14))
                            }
                            .padding(.horizontal, 20)
                        }

                        PrimaryButton("Generate Export", icon: "doc.badge.arrow.up") {
                            generateExport()
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("Export")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss.wrappedValue.dismiss() }.foregroundColor(.accentOrange)
                }
            }
        }
    }

    func generateExport() {
        let projects = selectedProject.map { [$0] } ?? projectStore.projects
        var lines: [String] = []

        switch exportFormat {
        case .summary:
            lines.append("BUILD TIME PRO — SUMMARY REPORT")
            lines.append("Generated: \(Date().formatted())")
            lines.append("---")
            for p in projects {
                lines.append("PROJECT: \(p.name)")
                lines.append("  Progress: \(Int(p.progress * 100))%")
                lines.append("  Stages: \(p.completedStages)/\(p.stages.count)")
                lines.append("  Duration: \(p.totalDuration) days")
                if p.hasDelays { lines.append("  Delay: +\(p.totalDelay) days") }
                lines.append("")
            }

        case .csv:
            lines.append("Project,Stage,Status,Planned Days,Actual Days,Delay Days,Start Date")
            for p in projects {
                for s in p.stages.sorted(by: { $0.order < $1.order }) {
                    lines.append("\(p.name),\(s.name),\(s.status.label),\(s.plannedDuration),\(s.actualDuration ?? 0),\(s.delayDays),\(s.startDate.formatted(.dateTime.year().month().day()))")
                }
            }

        case .detailed:
            lines.append("BUILD TIME PRO — DETAILED REPORT")
            lines.append("Generated: \(Date().formatted())")
            lines.append("===")
            for p in projects {
                lines.append("PROJECT: \(p.name.uppercased())")
                lines.append("Start: \(p.startDate.formatted(.dateTime.year().month().day()))")
                lines.append("Estimated End: \(p.endDate.formatted(.dateTime.year().month().day()))")
                lines.append("Progress: \(Int(p.progress * 100))%")
                lines.append("")
                lines.append("STAGES:")
                for s in p.stages.sorted(by: { $0.order < $1.order }) {
                    lines.append("  • \(s.name) [\(s.status.label)]")
                    lines.append("    Planned: \(s.plannedDuration)d  |  Start: \(s.startDate.formatted(.dateTime.month().day()))")
                    if s.isDelayed { lines.append("    ⚠ Delayed by \(s.delayDays) days") }
                    if !s.tasks.isEmpty {
                        lines.append("    Tasks: \(s.tasks.filter { $0.isCompleted }.count)/\(s.tasks.count) done")
                    }
                }
                lines.append("")
                let projDelays = projectStore.delays.filter { $0.projectID == p.id }
                if !projDelays.isEmpty {
                    lines.append("DELAYS:")
                    for d in projDelays {
                        lines.append("  • \(d.stageName): +\(d.delayDays)d [\(d.category.label)]")
                        if !d.reason.isEmpty { lines.append("    Reason: \(d.reason)") }
                    }
                }
                lines.append("---")
            }
        }

        exportedContent = lines.joined(separator: "\n")
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { exported = true }
    }
}

// MARK: - Activity History
struct ActivityHistoryView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss

    func projectName(for id: UUID?) -> String {
        guard let id = id else { return "" }
        return projectStore.projects.first(where: { $0.id == id })?.name ?? ""
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                if projectStore.activityLog.isEmpty {
                    EmptyStateView(icon: "clock.arrow.circlepath", title: "No Activity", subtitle: "Your action history will appear here.")
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 0) {
                            ForEach(projectStore.activityLog) { record in
                                ActivityRow(record: record, projectName: projectName(for: record.projectID))
                                Divider().background(Color.divider).padding(.leading, 60)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("Activity History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss.wrappedValue.dismiss() }.foregroundColor(.accentOrange)
                }
            }
        }
    }
}

struct ActivityRow: View {
    let record: ActivityRecord
    let projectName: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(record.type.color.opacity(0.15)).frame(width: 36, height: 36)
                Image(systemName: record.type.icon)
                    .font(.system(size: 14))
                    .foregroundColor(record.type.color)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(record.description)
                    .font(.body(14))
                    .foregroundColor(.textPrimary)
                HStack(spacing: 6) {
                    if !projectName.isEmpty {
                        Text(projectName).font(.caption(11)).foregroundColor(.accentOrangeSoft)
                        Text("·").foregroundColor(.textInactive)
                    }
                    Text(record.timestamp, style: .relative)
                        .font(.caption(11))
                        .foregroundColor(.textInactive)
                }
            }
            Spacer()
        }
        .padding(.vertical, 12)
    }
}
