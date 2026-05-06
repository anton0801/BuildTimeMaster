import SwiftUI

// MARK: - Add Delay
struct AddDelayView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    let stage: Stage
    let project: Project

    @State private var delayDays = ""
    @State private var reason = ""
    @State private var category: DelayCategory = .materials
    @State private var showError = false

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        // Stage info
                        BTPCard {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundColor(.statusDelay)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(stage.name).font(.heading(16)).foregroundColor(.textPrimary)
                                    Text(project.name).font(.caption(12)).foregroundColor(.textSecondary)
                                }
                                Spacer()
                            }
                            .padding(14)
                        }
                        .padding(.horizontal, 20)

                        // Days
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Delay Duration (days) *").font(.caption(13)).foregroundColor(.textSecondary)
                            BTPTextField(placeholder: "e.g. 3", text: $delayDays, icon: "clock.badge.exclamationmark")
                                .keyboardType(.numberPad)
                        }
                        .padding(.horizontal, 20)

                        // Category
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Category").font(.caption(13)).foregroundColor(.textSecondary)
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(DelayCategory.allCases, id: \.self) { cat in
                                    Button {
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { category = cat }
                                    } label: {
                                        HStack(spacing: 8) {
                                            Image(systemName: cat.icon)
                                            Text(cat.label).lineLimit(1)
                                        }
                                        .font(.caption(12))
                                        .foregroundColor(category == cat ? .white : .textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background((category == cat ? Color.statusDelay : Color.cardPrimary).cornerRadius(10))
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // Reason
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Reason / Notes").font(.caption(13)).foregroundColor(.textSecondary)
                            TextEditor(text: $reason)
                                .foregroundColor(.textPrimary)
                                .font(.body(15))
                                .frame(height: 100)
                                .padding(12)
                                .background(Color.cardPrimary.cornerRadius(12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
                        }
                        .padding(.horizontal, 20)

                        if showError {
                            Text("Delay duration is required.").font(.caption(13)).foregroundColor(.statusDelay).padding(.horizontal, 20)
                        }

                        PrimaryButton("Log Delay", icon: "exclamationmark.triangle") {
                            guard let days = Int(delayDays), days > 0 else {
                                withAnimation { showError = true }
                                return
                            }
                            let delay = DelayRecord(
                                stageID: stage.id,
                                projectID: project.id,
                                stageName: stage.name,
                                delayDays: days,
                                reason: reason,
                                category: category
                            )
                            projectStore.addDelay(delay)
                            dismiss.wrappedValue.dismiss()
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("Log Delay")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss.wrappedValue.dismiss() }.foregroundColor(.textSecondary)
                }
            }
        }
    }
}

// MARK: - Delay Detail
struct DelayDetailView: View {
    @EnvironmentObject var projectStore: ProjectStore
    let delay: DelayRecord
    @Environment(\.presentationMode) var dismiss
    @State private var showResolve = false
    @State private var showDelete = false

    var projectName: String {
        projectStore.projects.first(where: { $0.id == delay.projectID })?.name ?? "Unknown"
    }

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    // Header
                    BTPCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Image(systemName: delay.category.icon)
                                    .font(.system(size: 24))
                                    .foregroundColor(.statusDelay)
                                    .frame(width: 44, height: 44)
                                    .background(Color.statusDelay.opacity(0.15).cornerRadius(10))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(delay.category.label).font(.heading(16)).foregroundColor(.textPrimary)
                                    Text(projectName).font(.caption(12)).foregroundColor(.accentOrangeSoft)
                                }
                                Spacer()
                                if delay.resolved {
                                    Label("Resolved", systemImage: "checkmark.circle.fill")
                                        .font(.caption(11))
                                        .foregroundColor(.statusDone)
                                }
                            }

                            HStack(spacing: 0) {
                                InfoCell(label: "Stage", value: delay.stageName)
                                InfoCell(label: "Delay", value: "+\(delay.delayDays) days", color: .statusDelay)
                                InfoCell(label: "Recorded", value: delay.recordedAt.formatted(.dateTime.month().day()))
                            }

                            if !delay.reason.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Reason").font(.caption(11)).foregroundColor(.textInactive)
                                    Text(delay.reason).font(.body(14)).foregroundColor(.textSecondary)
                                }
                            }
                        }
                        .padding(16)
                    }
                    .padding(.horizontal, 20)

                    // Actions
                    if !delay.resolved {
                        SecondaryButton("Mark as Resolved", icon: "checkmark.circle") {
                            showResolve = true
                        }
                        .padding(.horizontal, 20)
                    }

                    Button {
                        showDelete = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Delete Delay Record")
                        }
                        .font(.body(15))
                        .foregroundColor(.statusDelay)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                    }
                }
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("Delay Details")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Resolve Delay?", isPresented: $showResolve) {
            Button("Resolve") { projectStore.resolveDelay(delay.id); dismiss.wrappedValue.dismiss() }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Delete Record?", isPresented: $showDelete) {
            Button("Delete", role: .destructive) { projectStore.deleteDelay(delay.id); dismiss.wrappedValue.dismiss() }
            Button("Cancel", role: .cancel) {}
        }
    }
}
