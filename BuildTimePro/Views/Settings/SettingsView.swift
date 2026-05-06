import SwiftUI
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss

    @State private var showProfile = false
    @State private var showDeleteConfirm = false
    @State private var showLogoutConfirm = false
    @State private var notificationStatus: String = "Unknown"
    @State private var showNotifDenied = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Profile card
                        Button { showProfile = true } label: {
                            BTPCard {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(LinearGradient.orangeGlow)
                                            .frame(width: 52, height: 52)
                                        Text(authVM.userInitials)
                                            .font(.heading(18))
                                            .foregroundColor(.white)
                                    }
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(authVM.userName)
                                            .font(.heading(16))
                                            .foregroundColor(.textPrimary)
                                        Text(authVM.userEmail)
                                            .font(.caption(13))
                                            .foregroundColor(.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.textInactive)
                                }
                                .padding(16)
                            }
                        }
                        .padding(.horizontal, 20)

                        // Appearance
                        SettingsSection(title: "Appearance") {
                            VStack(spacing: 0) {
                                SettingsRow(icon: "moon.fill", iconColor: .accentBlue, title: "Theme") {
                                    Picker("", selection: $appState.themeMode) {
                                        ForEach(ThemeMode.allCases, id: \.self) { mode in
                                            Text(mode.label).tag(mode)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 160)
                                    .colorScheme(.dark)
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                            }
                        }

                        // Units
                        SettingsSection(title: "Units & Display") {
                            VStack(spacing: 0) {
                                SettingsRow(icon: "ruler", iconColor: .accentOrange, title: "Time Unit") {
                                    Picker("", selection: $appState.timeUnit) {
                                        ForEach(TimeUnit.allCases, id: \.self) { u in
                                            Text(u.label).tag(u)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 140)
                                    .colorScheme(.dark)
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                                SettingsRow(icon: "calendar", iconColor: .accentBlue, title: "Week Starts") {
                                    Picker("", selection: $appState.calendarFirstDay) {
                                        Text("Sunday").tag(0)
                                        Text("Monday").tag(1)
                                    }
                                    .pickerStyle(.segmented)
                                    .frame(width: 160)
                                    .colorScheme(.dark)
                                }
                            }
                        }

                        // Notifications
                        SettingsSection(title: "Notifications") {
                            VStack(spacing: 0) {
                                SettingsRow(icon: "bell.fill", iconColor: .statusPlanned, title: "Push Notifications") {
                                    Toggle("", isOn: $appState.notificationsEnabled)
                                        .tint(.accentOrange)
                                        .onChange(of: appState.notificationsEnabled) { enabled in
                                            handleNotificationToggle(enabled)
                                        }
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                                SettingsRow(icon: "exclamationmark.triangle.fill", iconColor: .statusDelay, title: "Delay Alerts") {
                                    Toggle("", isOn: $appState.delayAlertsEnabled)
                                        .tint(.accentOrange)
                                        .onChange(of: appState.delayAlertsEnabled) { enabled in
                                            if enabled { scheduleDelayNotifications() }
                                            else { cancelDelayNotifications() }
                                        }
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                                SettingsRow(icon: "chart.bar.fill", iconColor: .accentBlue, title: "Weekly Report") {
                                    Toggle("", isOn: $appState.weeklyReportEnabled)
                                        .tint(.accentOrange)
                                        .onChange(of: appState.weeklyReportEnabled) { enabled in
                                            if enabled { scheduleWeeklyReport() }
                                            else { cancelWeeklyReport() }
                                        }
                                }

                                if showNotifDenied {
                                    HStack {
                                        Image(systemName: "exclamationmark.circle")
                                            .foregroundColor(.statusDelay)
                                            .font(.system(size: 13))
                                        Text("Notifications denied. Enable in Settings → Build Time Pro.")
                                            .font(.caption(12))
                                            .foregroundColor(.statusDelay)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                }
                            }
                        }

                        // Data
                        SettingsSection(title: "Data") {
                            VStack(spacing: 0) {
                                SettingsRow(icon: "folder.fill", iconColor: .accentOrange, title: "Projects") {
                                    Text("\(projectStore.totalProjects)")
                                        .font(.mono(14))
                                        .foregroundColor(.textInactive)
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                                SettingsRow(icon: "exclamationmark.triangle", iconColor: .statusDelay, title: "Delays Recorded") {
                                    Text("\(projectStore.delays.count)")
                                        .font(.mono(14))
                                        .foregroundColor(.textInactive)
                                }
                            }
                        }

                        // About
                        SettingsSection(title: "About") {
                            VStack(spacing: 0) {
                                SettingsRow(icon: "info.circle.fill", iconColor: .accentBlue, title: "Version") {
                                    Text("1.0.0").font(.mono(14)).foregroundColor(.textInactive)
                                }
                                Divider().background(Color.divider).padding(.leading, 52)
                                SettingsRow(icon: "envelope.fill", iconColor: .accentBlue, title: "Contact Support") {
                                    Image(systemName: "chevron.right").foregroundColor(.textInactive)
                                }
                                .onTapGesture {
                                    if let url = URL(string: "mailto:support@buildtimepro.com") {
                                        UIApplication.shared.open(url)
                                    }
                                }
                            }
                        }

                        // Account actions
                        VStack(spacing: 12) {
                            Button { showLogoutConfirm = true } label: {
                                HStack {
                                    Image(systemName: "arrow.right.square")
                                    Text("Log Out")
                                }
                                .font(.heading(15))
                                .foregroundColor(.textSecondary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.cardPrimary.cornerRadius(14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.divider, lineWidth: 1))
                            }

                            Button { showDeleteConfirm = true } label: {
                                HStack {
                                    Image(systemName: "trash.fill")
                                    Text("Delete Account")
                                }
                                .font(.heading(15))
                                .foregroundColor(.statusDelay)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.statusDelay.opacity(0.1).cornerRadius(14))
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.statusDelay.opacity(0.3), lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss.wrappedValue.dismiss() }.foregroundColor(.accentOrange)
                }
            }
            .sheet(isPresented: $showProfile) { ProfileView() }
            .alert("Log Out?", isPresented: $showLogoutConfirm) {
                Button("Log Out", role: .destructive) {
                    authVM.logout()
                    dismiss.wrappedValue.dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
            .alert("Delete Account?", isPresented: $showDeleteConfirm) {
                Button("Delete Everything", role: .destructive) {
                    authVM.deleteAccount()
                    dismiss.wrappedValue.dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently deletes your account and all project data. This cannot be undone.")
            }
        }
    }

    // MARK: - Notification logic
    func handleNotificationToggle(_ enabled: Bool) {
        if enabled {
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                DispatchQueue.main.async {
                    if granted {
                        showNotifDenied = false
                        scheduleDelayNotifications()
                    } else {
                        appState.notificationsEnabled = false
                        showNotifDenied = true
                    }
                }
            }
        } else {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            showNotifDenied = false
        }
    }

    func scheduleDelayNotifications() {
        guard appState.notificationsEnabled else { return }
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        for project in projectStore.projects {
            for stage in project.stages where stage.status == .inProgress {
                let content = UNMutableNotificationContent()
                content.title = "Stage Running Late ⚠️"
                content.body = "\(stage.name) in \(project.name) may be delayed. Check the timeline."
                content.sound = .default

                let expectedEnd = stage.plannedEndDate
                guard expectedEnd > Date() else { continue }
                let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: expectedEnd)
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
                let req = UNNotificationRequest(identifier: "delay_\(stage.id)", content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(req)
            }
        }
    }

    func cancelDelayNotifications() {
        let ids = projectStore.projects.flatMap { $0.stages }.map { "delay_\($0.id)" }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    func scheduleWeeklyReport() {
        guard appState.notificationsEnabled else { return }
        let content = UNMutableNotificationContent()
        content.title = "Weekly Progress Report 📊"
        content.body = "You have \(projectStore.activeProjects) active projects. Tap to see your weekly summary."
        content.sound = .default

        var comps = DateComponents()
        comps.weekday = 2 // Monday
        comps.hour = 9
        comps.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let req = UNNotificationRequest(identifier: "weekly_report", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    func cancelWeeklyReport() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["weekly_report"])
    }
}

// MARK: - Settings Helpers
struct SettingsSection<Content: View>: View {
    let title: String
    let content: Content
    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(.textInactive)
                .padding(.horizontal, 20)
            BTPCard {
                content
            }
            .padding(.horizontal, 20)
        }
    }
}

struct SettingsRow<Trailing: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let trailing: Trailing

    init(icon: String, iconColor: Color, title: String, @ViewBuilder trailing: () -> Trailing) {
        self.icon = icon
        self.iconColor = iconColor
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(iconColor.opacity(0.2)).frame(width: 32, height: 32)
                Image(systemName: icon).font(.system(size: 14, weight: .semibold)).foregroundColor(iconColor)
            }
            Text(title).font(.body(15)).foregroundColor(.textPrimary)
            Spacer()
            trailing
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

// MARK: - Profile
struct ProfileView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Environment(\.presentationMode) var dismiss
    @State private var editingName = ""
    @State private var saved = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                VStack(spacing: 24) {
                    // Avatar
                    ZStack {
                        Circle().fill(LinearGradient.orangeGlow).frame(width: 80, height: 80)
                        Text(authVM.userInitials)
                            .font(.display(28))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 20)

                    // Name field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Display Name").font(.caption(13)).foregroundColor(.textSecondary)
                        BTPTextField(placeholder: "Your name", text: $editingName, icon: "person")
                    }
                    .padding(.horizontal, 20)

                    // Email (read-only)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email").font(.caption(13)).foregroundColor(.textSecondary)
                        HStack {
                            Image(systemName: "envelope").foregroundColor(.textInactive)
                            Text(authVM.userEmail)
                                .font(.body(15))
                                .foregroundColor(.textInactive)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .background(Color.cardPrimary.opacity(0.5).cornerRadius(12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
                    }
                    .padding(.horizontal, 20)

                    if saved {
                        HStack {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(.statusDone)
                            Text("Profile saved!").foregroundColor(.statusDone)
                        }
                        .font(.body(14))
                        .transition(.scale.combined(with: .opacity))
                    }

                    PrimaryButton("Save Changes", icon: "checkmark") {
                        guard !editingName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        authVM.updateProfile(name: editingName.trimmingCharacters(in: .whitespaces))
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { saved = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { saved = false }
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer()
                }
            }
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss.wrappedValue.dismiss() }.foregroundColor(.accentOrange)
                }
            }
            .onAppear { editingName = authVM.userName }
        }
    }
}
