import SwiftUI

struct TimelineView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @State private var selectedProject: Project?
    @State private var showCalendar = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Text("Timeline")
                            .font(.display(24))
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button { showCalendar = true } label: {
                            Image(systemName: "calendar")
                                .font(.system(size: 18))
                                .foregroundColor(.accentBlue)
                                .frame(width: 40, height: 40)
                                .background(Color.accentBlue.opacity(0.15).cornerRadius(10))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    // Project selector
                    if !projectStore.projects.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(projectStore.projects) { p in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                            selectedProject = selectedProject?.id == p.id ? nil : p
                                        }
                                    } label: {
                                        HStack(spacing: 6) {
                                            Circle().fill(Color(hex: p.colorHex)).frame(width: 8, height: 8)
                                            Text(p.name)
                                                .font(.caption(13))
                                                .foregroundColor(selectedProject?.id == p.id ? .white : .textSecondary)
                                        }
                                        .padding(.horizontal, 14).padding(.vertical, 8)
                                        .background(
                                            (selectedProject?.id == p.id ? Color(hex: p.colorHex) : Color.cardPrimary)
                                                .cornerRadius(20)
                                        )
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                        .padding(.bottom, 12)
                    }

                    if projectStore.projects.isEmpty {
                        EmptyStateView(icon: "timeline.selection", title: "No Projects", subtitle: "Create a project to see its timeline here.")
                            .frame(maxHeight: .infinity)
                    } else {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 24) {
                                let toShow = selectedProject.map { [$0] } ?? projectStore.projects
                                ForEach(toShow) { project in
                                    let current = projectStore.projects.first(where: { $0.id == project.id }) ?? project
                                    ProjectTimelineSection(project: current)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCalendar) { CalendarView() }
        }
        .navigationViewStyle(.stack)
    }
}

struct ProjectTimelineSection: View {
    let project: Project
    @EnvironmentObject var projectStore: ProjectStore

    var sortedStages: [Stage] { project.stages.sorted { $0.order < $1.order } }
    var totalDays: Int { max(project.totalDuration, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Project header
            HStack {
                Circle().fill(Color(hex: project.colorHex)).frame(width: 10, height: 10)
                Text(project.name).font(.heading(16)).foregroundColor(.textPrimary)
                Spacer()
                Text("\(Int(project.progress * 100))%").font(.mono(13)).foregroundColor(Color(hex: project.colorHex))
            }

            // Gantt chart
            BTPCard {
                VStack(spacing: 0) {
                    // Header legend
                    HStack {
                        Text("Stage").font(.caption(10)).foregroundColor(.textInactive).frame(width: 90, alignment: .leading)
                        Spacer()
                        Text("Timeline →").font(.caption(10)).foregroundColor(.textInactive)
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 10)

                    Divider().background(Color.divider).padding(.horizontal, 12)

                    ForEach(Array(sortedStages.enumerated()), id: \.element.id) { idx, stage in
                        GanttRow(stage: stage, project: project, totalDays: totalDays)
                        if idx < sortedStages.count - 1 {
                            Divider().background(Color.divider.opacity(0.5)).padding(.leading, 12)
                        }
                    }
                    .padding(.bottom, 10)
                }
            }

            // Legend
            HStack(spacing: 16) {
                LegendItem(color: .statusDone, label: "Done")
                LegendItem(color: .accentOrange, label: "In Progress")
                LegendItem(color: .statusPlanned, label: "Planned")
                LegendItem(color: .statusDelay, label: "Delay")
            }
            .padding(.leading, 4)
        }
    }
}

struct GanttRow: View {
    let stage: Stage
    let project: Project
    let totalDays: Int

    var offsetFraction: Double {
        let dayOffset = Calendar.current.dateComponents([.day], from: project.startDate, to: stage.startDate).day ?? 0
        return max(0, min(Double(dayOffset) / Double(totalDays), 0.95))
    }

    var widthFraction: Double {
        let dur = stage.status == .done ? (stage.actualDuration ?? stage.plannedDuration) : stage.plannedDuration
        return max(0.04, min(Double(dur) / Double(totalDays), 1.0 - offsetFraction))
    }

    var barColor: Color {
        switch stage.status {
        case .done:       return .statusDone
        case .inProgress: return .accentOrange
        case .planned:    return .statusPlanned
        case .delayed:    return .statusDelay
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            Text(stage.name)
                .font(.caption(11))
                .foregroundColor(.textSecondary)
                .lineLimit(1)
                .frame(width: 90, alignment: .leading)
                .padding(.leading, 12)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    // Track
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.divider.opacity(0.4))
                        .frame(height: 14)

                    // Bar
                    RoundedRectangle(cornerRadius: 3)
                        .fill(barColor.opacity(0.85))
                        .frame(width: max(8, geo.size.width * widthFraction), height: 14)
                        .offset(x: geo.size.width * offsetFraction)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: widthFraction)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: offsetFraction)

                    // Today marker
                    let todayOffset = Double(Calendar.current.dateComponents([.day], from: project.startDate, to: Date()).day ?? 0) / Double(totalDays)
                    if todayOffset > 0 && todayOffset < 1 {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color.white.opacity(0.4))
                            .frame(width: 1.5, height: 22)
                            .offset(x: geo.size.width * todayOffset - 0.75)
                    }
                }
                .frame(height: 22)
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .padding(.horizontal, 10)
        }
        .frame(height: 40)
    }
}

struct LegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 12, height: 8)
            Text(label).font(.caption(10)).foregroundColor(.textInactive)
        }
    }
}

struct BuildTimeMasterConsentView: View {
    let viewModel: BuildTimeMasterViewModel
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                Image("time_pro")
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .ignoresSafeArea().opacity(0.9)
                
                if geometry.size.width < geometry.size.height {
                    VStack(spacing: 12) {
                        Spacer()
                        titleText
                            .multilineTextAlignment(.center)
                        subtitleText
                            .multilineTextAlignment(.center)
                        actionButtons
                    }
                    .padding(.bottom, 24)
                } else {
                    HStack {
                        Spacer()
                        VStack(alignment: .leading, spacing: 12) {
                            Spacer()
                            titleText
                            subtitleText
                        }
                        Spacer()
                        VStack {
                            Spacer()
                            actionButtons
                        }
                        Spacer()
                    }
                    .padding(.bottom, 24)
                }
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            actBtn1
            actBtn2
        }
        .padding(.horizontal, 12)
    }
    
    private var actBtn1: some View {
        Button {
            viewModel.acceptConsent()
        } label: {
            Image("time_claim")
                .resizable()
                .frame(width: 300, height: 55)
        }
    }
    
    private var titleText: some View {
        Text("ALLOW NOTIFICATIONS ABOUT\nBONUSES AND PROMOS")
            .font(.system(size: 24, weight: .heavy, design: .rounded))
            .foregroundColor(.white)
            .padding(.horizontal, 12)
    }
    
    private var actBtn2: some View {
        Button {
            viewModel.skipConsent()
        } label: {
            Text("Skip")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.3))
        }
    }
    
    private var subtitleText: some View {
        Text("STAY TUNED WITH BEST OFFERS FROM\nOUR CASINO")
            .font(.system(size: 16, weight: .bold, design: .rounded))
            .foregroundColor(.white.opacity(0.7))
            .padding(.horizontal, 12)
    }

}


struct CalendarView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    @State private var selectedDate = Date()
    @State private var displayMonth = Date()

    var calendar = Calendar.current

    var eventsOnSelected: [(Project, Stage)] {
        projectStore.projects.flatMap { p in
            p.stages.compactMap { s -> (Project, Stage)? in
                if calendar.isDate(s.startDate, inSameDayAs: selectedDate) ||
                   calendar.isDate(s.plannedEndDate, inSameDayAs: selectedDate) {
                    return (p, s)
                }
                return nil
            }
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        // Month nav
                        HStack {
                            Button { changeMonth(by: -1) } label: {
                                Image(systemName: "chevron.left").foregroundColor(.accentOrange)
                            }
                            Spacer()
                            Text(displayMonth, formatter: monthFormatter)
                                .font(.heading(18))
                                .foregroundColor(.textPrimary)
                            Spacer()
                            Button { changeMonth(by: 1) } label: {
                                Image(systemName: "chevron.right").foregroundColor(.accentOrange)
                            }
                        }
                        .padding(.horizontal, 20)

                        // Day headers
                        HStack(spacing: 0) {
                            ForEach(["Su","Mo","Tu","We","Th","Fr","Sa"], id: \.self) { d in
                                Text(d).font(.caption(12)).foregroundColor(.textInactive).frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 20)

                        // Grid
                        let days = calendarDays(for: displayMonth)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                            ForEach(days, id: \.self) { date in
                                if let date = date {
                                    DayCell(date: date, selectedDate: $selectedDate, hasEvents: hasEvents(date))
                                } else {
                                    Color.clear.frame(height: 40)
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        Divider().background(Color.divider).padding(.horizontal, 20)

                        // Events for selected day
                        VStack(alignment: .leading, spacing: 10) {
                            Text(selectedDate, formatter: dayFormatter)
                                .font(.heading(16))
                                .foregroundColor(.textPrimary)
                                .padding(.horizontal, 20)

                            if eventsOnSelected.isEmpty {
                                Text("No stages start or end on this date.")
                                    .font(.body(14))
                                    .foregroundColor(.textInactive)
                                    .padding(.horizontal, 20)
                            } else {
                                ForEach(eventsOnSelected, id: \.1.id) { (proj, stage) in
                                    BTPCard {
                                        HStack {
                                            Circle().fill(Color(hex: proj.colorHex)).frame(width: 8, height: 8)
                                            Text(proj.name).font(.caption(12)).foregroundColor(.textSecondary)
                                            Spacer()
                                        }
                                        HStack {
                                            Text(stage.name).font(.heading(15)).foregroundColor(.textPrimary)
                                            Spacer()
                                            StatusBadge(status: stage.status)
                                        }
                                        .padding(.top, 4)
                                    }
                                    .padding(.horizontal, 20)
                                }
                            }
                        }

                        Spacer().frame(height: 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss.wrappedValue.dismiss() }.foregroundColor(.accentOrange)
                }
            }
        }
    }

    func hasEvents(_ date: Date) -> Bool {
        projectStore.projects.contains { p in
            p.stages.contains { s in
                calendar.isDate(s.startDate, inSameDayAs: date) || calendar.isDate(s.plannedEndDate, inSameDayAs: date)
            }
        }
    }

    func changeMonth(by offset: Int) {
        displayMonth = calendar.date(byAdding: .month, value: offset, to: displayMonth) ?? displayMonth
    }

    func calendarDays(for month: Date) -> [Date?] {
        let comps = calendar.dateComponents([.year, .month], from: month)
        guard let firstDay = calendar.date(from: comps),
              let range = calendar.range(of: .day, in: .month, for: firstDay) else { return [] }
        let weekday = calendar.component(.weekday, from: firstDay) - 1
        var days: [Date?] = Array(repeating: nil, count: weekday)
        for day in range {
            days.append(calendar.date(byAdding: .day, value: day - 1, to: firstDay))
        }
        return days
    }

    var monthFormatter: DateFormatter {
        let f = DateFormatter(); f.dateFormat = "MMMM yyyy"; return f
    }
    var dayFormatter: DateFormatter {
        let f = DateFormatter(); f.dateFormat = "EEEE, MMMM d"; return f
    }
}

struct DayCell: View {
    let date: Date
    @Binding var selectedDate: Date
    let hasEvents: Bool
    let calendar = Calendar.current

    var isSelected: Bool { calendar.isDate(date, inSameDayAs: selectedDate) }
    var isToday: Bool { calendar.isDateInToday(date) }

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { selectedDate = date }
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 14, weight: isSelected || isToday ? .bold : .regular, design: .rounded))
                    .foregroundColor(isSelected ? .white : isToday ? .accentOrange : .textPrimary)
                    .frame(width: 36, height: 36)
                    .background(
                        Circle().fill(isSelected ? Color.accentOrange : isToday ? Color.accentOrange.opacity(0.15) : Color.clear)
                    )
                if hasEvents {
                    Circle().fill(isSelected ? Color.white : Color.accentBlue).frame(width: 4, height: 4)
                } else {
                    Color.clear.frame(width: 4, height: 4)
                }
            }
        }
    }
}
