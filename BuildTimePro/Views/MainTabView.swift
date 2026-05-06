import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @EnvironmentObject var projectStore: ProjectStore

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(0)
                ProjectsView()
                    .tag(1)
                TimelineView()
                    .tag(2)
                TasksView()
                    .tag(3)
                ReportsView()
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            CustomTabBar(selectedTab: $selectedTab)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct TabItem {
    let icon: String
    let label: String
    let badge: Int
}

struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @EnvironmentObject var projectStore: ProjectStore

    var tabs: [TabItem] {
        [
            TabItem(icon: "square.grid.2x2.fill", label: "Dashboard", badge: 0),
            TabItem(icon: "folder.fill", label: "Projects", badge: 0),
            TabItem(icon: "timeline.selection", label: "Timeline", badge: 0),
            TabItem(icon: "checkmark.square.fill", label: "Tasks", badge: projectStore.allTasks.filter({ !$0.isCompleted }).count),
            TabItem(icon: "chart.bar.fill", label: "Reports", badge: projectStore.activeDelays.count)
        ]
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<tabs.count, id: \.self) { i in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        selectedTab = i
                    }
                } label: {
                    TabBarItem(item: tabs[i], isSelected: selectedTab == i)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 12)
        .padding(.bottom, max(0, (UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.windows.first?.safeAreaInsets.bottom ?? 0) - 8) + 12)
        .background(
            Color.bgSoft
                .shadow(color: Color.black.opacity(0.5), radius: 20, y: -4)
        )
    }
}

struct TabBarItem: View {
    let item: TabItem
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: item.icon)
                    .font(.system(size: 22, weight: isSelected ? .bold : .regular))
                    .foregroundColor(isSelected ? .accentOrange : .textInactive)
                    .scaleEffect(isSelected ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isSelected)

                if item.badge > 0 {
                    Text("\(min(item.badge, 99))")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(Color.statusDelay.cornerRadius(6))
                        .offset(x: 8, y: -4)
                }
            }

            Text(item.label)
                .font(.system(size: 10, weight: isSelected ? .semibold : .regular, design: .rounded))
                .foregroundColor(isSelected ? .accentOrange : .textInactive)
        }
        .padding(.vertical, 4)
    }
}
