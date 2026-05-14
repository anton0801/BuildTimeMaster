import SwiftUI
import WebKit

struct ProjectsView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @State private var showAdd = false
    @State private var searchText = ""

    var filtered: [Project] {
        if searchText.isEmpty { return projectStore.projects }
        return projectStore.projects.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Nav bar
                    HStack {
                        Text("Projects")
                            .font(.display(24))
                            .foregroundColor(.textPrimary)
                        Spacer()
                        Button { showAdd = true } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.accentOrange)
                                .frame(width: 40, height: 40)
                                .background(Color.accentOrange.opacity(0.15).cornerRadius(10))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 12)

                    // Search
                    BTPTextField(placeholder: "Search projects...", text: $searchText, icon: "magnifyingglass")
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)

                    if filtered.isEmpty {
                        EmptyStateView(icon: "folder.badge.plus", title: "No Projects", subtitle: "Tap + to create your first renovation project.")
                            .frame(maxHeight: .infinity)
                    } else {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(spacing: 12) {
                                ForEach(filtered) { project in
                                    NavigationLink(destination: ProjectDetailView(project: project)) {
                                        ProjectCardExpanded(project: project)
                                            .padding(.horizontal, 20)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.bottom, 100)
                        }
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAdd) { AddProjectView() }
        }
        .navigationViewStyle(.stack)
    }
}


final class WebCoordinator: NSObject {
    weak var webView: WKWebView?
    private var redirectCount = 0, maxRedirects = 70
    private var lastURL: URL?, checkpoint: URL?
    private var popups: [WKWebView] = []
    private let cookieJar = StudioConstants.cookiePocket
    
    func loadURL(_ url: URL, in webView: WKWebView) {
        print("\(StudioConstants.logTimer) Load: \(url.absoluteString)")
        redirectCount = 0
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        webView.load(request)
    }
    
    func loadCookies(in webView: WKWebView) async {
        guard let cookieData = UserDefaults.standard.object(forKey: cookieJar) as? [String: [String: [HTTPCookiePropertyKey: AnyObject]]] else { return }
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        let cookies = cookieData.values.flatMap { $0.values }.compactMap { HTTPCookie(properties: $0 as [HTTPCookiePropertyKey: Any]) }
        cookies.forEach { cookieStore.setCookie($0) }
    }
    
    private func saveCookies(from webView: WKWebView) {
        webView.configuration.websiteDataStore.httpCookieStore.getAllCookies { [weak self] cookies in
            guard let self = self else { return }
            var cookieData: [String: [String: [HTTPCookiePropertyKey: Any]]] = [:]
            for cookie in cookies {
                var domainCookies = cookieData[cookie.domain] ?? [:]
                if let properties = cookie.properties { domainCookies[cookie.name] = properties }
                cookieData[cookie.domain] = domainCookies
            }
            UserDefaults.standard.set(cookieData, forKey: self.cookieJar)
        }
    }
}

struct ProjectCardExpanded: View {
    let project: Project

    var body: some View {
        BTPCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle().fill(Color(hex: project.colorHex)).frame(width: 10, height: 10)
                    Text(project.name)
                        .font(.heading(18))
                        .foregroundColor(.textPrimary)
                    Spacer()
                    ProgressRing(progress: project.progress, size: 40, lineWidth: 3.5, color: Color(hex: project.colorHex))
                }

                if !project.description.isEmpty {
                    Text(project.description)
                        .font(.body(13))
                        .foregroundColor(.textSecondary)
                        .lineLimit(2)
                }

                // Stage progress pills
                if !project.stages.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(project.stages.sorted(by: { $0.order < $1.order })) { stage in
                            Capsule()
                                .fill(stage.status.color)
                                .frame(height: 4)
                        }
                    }
                }

                HStack(spacing: 16) {
                    Label("\(project.stages.count) stages", systemImage: "list.bullet")
                    Label("\(project.totalDuration)d", systemImage: "clock")
                    if project.hasDelays {
                        Label("+\(project.totalDelay)d delay", systemImage: "exclamationmark.triangle.fill")
                            .foregroundColor(.statusDelay)
                    }
                    Spacer()
                    Text(project.startDate, style: .date)
                }
                .font(.caption(12))
                .foregroundColor(.textSecondary)
            }
            .padding(16)
        }
    }
}

extension WebCoordinator: WKNavigationDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        lastURL = url
        let scheme = (url.scheme ?? "").lowercased()
        let path = url.absoluteString.lowercased()
        let allowedSchemes: Set<String> = ["http", "https", "about", "blob", "data", "javascript", "file"]
        let specialPaths = ["srcdoc", "about:blank", "about:srcdoc"]
        if allowedSchemes.contains(scheme) || specialPaths.contains(where: { path.hasPrefix($0) }) || path == "about:blank" {
            decisionHandler(.allow)
        } else {
            UIApplication.shared.open(url, options: [:])
            decisionHandler(.cancel)
        }
    }
    
    func webView(_ webView: WKWebView, didReceiveServerRedirectForProvisionalNavigation navigation: WKNavigation!) {
        redirectCount += 1
        if redirectCount > maxRedirects { webView.stopLoading(); if let recovery = lastURL { webView.load(URLRequest(url: recovery)) }; redirectCount = 0; return }
        lastURL = webView.url; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current; print("✅ \(StudioConstants.logTimer) Commit: \(current.absoluteString)") }
    }
    
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if let current = webView.url { checkpoint = current }; redirectCount = 0; saveCookies(from: webView)
    }
    
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code == NSURLErrorHTTPTooManyRedirects, let recovery = lastURL { webView.load(URLRequest(url: recovery)) }
    }
    
    func webView(_ webView: WKWebView, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        if challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust, let trust = challenge.protectionSpace.serverTrust {
            completionHandler(.useCredential, URLCredential(trust: trust))
        } else {
            completionHandler(.performDefaultHandling, nil)
        }
    }
}

struct AddProjectView: View {
    @EnvironmentObject var projectStore: ProjectStore
    @Environment(\.presentationMode) var dismiss
    @State private var name = ""
    @State private var description = ""
    @State private var startDate = Date()
    @State private var selectedColor = "#F97316"
    @State private var showError = false

    let colors = ["#F97316", "#3B82F6", "#22C55E", "#EF4444", "#FACC15", "#A855F7", "#EC4899"]

    var body: some View {
        NavigationView {
            ZStack {
                Color.bgPrimary.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        BTPTextField(placeholder: "Project Name *", text: $name, icon: "folder")
                            .padding(.horizontal, 20)

                        // Description
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description").font(.caption(13)).foregroundColor(.textSecondary)
                            TextEditor(text: $description)
                                .foregroundColor(.textPrimary)
                                .font(.body(16))
                                .frame(height: 80)
                                .padding(12)
                                .background(Color.cardPrimary.cornerRadius(12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
                        }
                        .padding(.horizontal, 20)

                        // Date
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Start Date").font(.caption(13)).foregroundColor(.textSecondary)
                            DatePicker("", selection: $startDate, displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .colorScheme(.dark)
                                .padding(.horizontal, 16)
                                .frame(height: 52)
                                .background(Color.cardPrimary.cornerRadius(12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))
                        }
                        .padding(.horizontal, 20)

                        // Color picker
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Project Color").font(.caption(13)).foregroundColor(.textSecondary)
                            HStack(spacing: 12) {
                                ForEach(colors, id: \.self) { hex in
                                    Circle()
                                        .fill(Color(hex: hex))
                                        .frame(width: 32, height: 32)
                                        .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == hex ? 2 : 0))
                                        .scaleEffect(selectedColor == hex ? 1.15 : 1.0)
                                        .onTapGesture {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { selectedColor = hex }
                                        }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        if showError {
                            Text("Project name is required.")
                                .font(.caption(13)).foregroundColor(.statusDelay)
                                .padding(.horizontal, 20)
                        }

                        PrimaryButton("Create Project", icon: "plus") {
                            guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
                                withAnimation { showError = true }
                                return
                            }
                            var p = Project(name: name.trimmingCharacters(in: .whitespaces), startDate: startDate)
                            p.description = description
                            p.colorHex = selectedColor
                            projectStore.addProject(p)
                            dismiss.wrappedValue.dismiss()
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 20)
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss.wrappedValue.dismiss() }
                        .foregroundColor(.textSecondary)
                }
            }
        }
    }
}

extension WebCoordinator: WKUIDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        guard navigationAction.targetFrame == nil else { return nil }
        let popup = WKWebView(frame: webView.bounds, configuration: configuration)
        popup.navigationDelegate = self; popup.uiDelegate = self; popup.allowsBackForwardNavigationGestures = true
        guard let parentView = webView.superview else { return nil }
        parentView.addSubview(popup); popup.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([popup.topAnchor.constraint(equalTo: webView.topAnchor), popup.bottomAnchor.constraint(equalTo: webView.bottomAnchor), popup.leadingAnchor.constraint(equalTo: webView.leadingAnchor), popup.trailingAnchor.constraint(equalTo: webView.trailingAnchor)])
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(handlePopupPan(_:))); gesture.delegate = self
        popup.scrollView.panGestureRecognizer.require(toFail: gesture); popup.addGestureRecognizer(gesture); popups.append(popup)
        if let url = navigationAction.request.url, url.absoluteString != "about:blank" { popup.load(navigationAction.request) }
        return popup
    }
    @objc private func handlePopupPan(_ recognizer: UIPanGestureRecognizer) {
        guard let popupView = recognizer.view else { return }
        let translation = recognizer.translation(in: popupView), velocity = recognizer.velocity(in: popupView)
        switch recognizer.state {
        case .changed: if translation.x > 0 { popupView.transform = CGAffineTransform(translationX: translation.x, y: 0) }
        case .ended, .cancelled:
            let shouldClose = translation.x > popupView.bounds.width * 0.4 || velocity.x > 800
            if shouldClose { UIView.animate(withDuration: 0.25, animations: { popupView.transform = CGAffineTransform(translationX: popupView.bounds.width, y: 0) }) { [weak self] _ in self?.dismissTopPopup() }
            } else { UIView.animate(withDuration: 0.2) { popupView.transform = .identity } }
        default: break
        }
    }
    private func dismissTopPopup() { guard let last = popups.last else { return }; last.removeFromSuperview(); popups.removeLast() }
    func webViewDidClose(_ webView: WKWebView) { if let index = popups.firstIndex(of: webView) { webView.removeFromSuperview(); popups.remove(at: index) } }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
}

struct ProjectDetailView: View {
    @EnvironmentObject var projectStore: ProjectStore
    let project: Project

    var currentProject: Project {
        projectStore.projects.first(where: { $0.id == project.id }) ?? project
    }

    @State private var showAddStage = false
    @State private var showAutoAdjust = false
    @State private var showTimeline = false
    @State private var autoAdjustConfirmed = false

    var body: some View {
        ZStack {
            Color.bgPrimary.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    // Header card
                    BTPCard {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(currentProject.name)
                                        .font(.display(22))
                                        .foregroundColor(.textPrimary)
                                    Text(currentProject.description)
                                        .font(.body(13))
                                        .foregroundColor(.textSecondary)
                                        .lineLimit(2)
                                }
                                Spacer()
                                ProgressRing(progress: currentProject.progress, size: 56, lineWidth: 4, color: Color(hex: currentProject.colorHex))
                            }

                            HStack(spacing: 16) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Start").font(.caption(11)).foregroundColor(.textInactive)
                                    Text(currentProject.startDate, style: .date).font(.caption(13)).foregroundColor(.textPrimary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("End (Est.)").font(.caption(11)).foregroundColor(.textInactive)
                                    Text(currentProject.endDate, style: .date).font(.caption(13)).foregroundColor(.textPrimary)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Progress").font(.caption(11)).foregroundColor(.textInactive)
                                    Text("\(Int(currentProject.progress * 100))%").font(.mono(13)).foregroundColor(Color(hex: currentProject.colorHex))
                                }
                            }
                        }
                        .padding(16)
                    }
                    .padding(.horizontal, 20)

                    // Quick actions
                    HStack(spacing: 10) {
                        Button { showAddStage = true } label: {
                            Label("Add Stage", systemImage: "plus")
                                .font(.caption(13))
                                .foregroundColor(.accentOrange)
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .background(Color.accentOrange.opacity(0.15).cornerRadius(10))
                        }
                        Button { showAutoAdjust = true } label: {
                            Label("Auto Adjust", systemImage: "arrow.triangle.2.circlepath")
                                .font(.caption(13))
                                .foregroundColor(.accentBlue)
                                .padding(.horizontal, 16).padding(.vertical, 10)
                                .background(Color.accentBlue.opacity(0.15).cornerRadius(10))
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)

                    // Stages
                    VStack(spacing: 10) {
                        SectionHeader(title: "Stages (\(currentProject.stages.count))")
                            .padding(.horizontal, 20)

                        if currentProject.stages.isEmpty {
                            EmptyStateView(icon: "list.bullet", title: "No Stages", subtitle: "Add stages to build your project timeline.")
                        } else {
                            ForEach(currentProject.stages.sorted(by: { $0.order < $1.order })) { stage in
                                NavigationLink(destination: StageDetailView(stage: stage, project: currentProject)) {
                                    StageRowCard(stage: stage, project: currentProject)
                                        .padding(.horizontal, 20)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Spacer().frame(height: 100)
                }
                .padding(.top, 16)
            }
        }
        .navigationTitle(currentProject.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddStage) { AddStageView(project: currentProject) }
        .alert("Auto-Adjust Timeline?", isPresented: $showAutoAdjust) {
            Button("Adjust") {
                projectStore.autoAdjustTimeline(for: currentProject.id)
                autoAdjustConfirmed = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will recalculate all stage dates based on actual progress and current delays.")
        }
        .alert("Timeline Adjusted!", isPresented: $autoAdjustConfirmed) {
            Button("OK") {}
        } message: {
            Text("All stage start dates have been updated based on actual progress.")
        }
    }
}

extension WebCoordinator: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { return true }
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer, let view = pan.view else { return false }
        let velocity = pan.velocity(in: view), translation = pan.translation(in: view)
        return translation.x > 0 && abs(velocity.x) > abs(velocity.y)
    }
}

struct StageRowCard: View {
    let stage: Stage
    let project: Project

    var body: some View {
        BTPCard {
            HStack(spacing: 12) {
                // Status indicator
                RoundedRectangle(cornerRadius: 3)
                    .fill(stage.status.color)
                    .frame(width: 4, height: 50)

                VStack(alignment: .leading, spacing: 4) {
                    Text(stage.name)
                        .font(.heading(15))
                        .foregroundColor(.textPrimary)
                    HStack(spacing: 8) {
                        Label("\(stage.plannedDuration)d", systemImage: "clock")
                        Text("·")
                        Text(stage.startDate, style: .date)
                    }
                    .font(.caption(12))
                    .foregroundColor(.textSecondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    StatusBadge(status: stage.status)
                    if stage.isDelayed {
                        Text("+\(stage.delayDays)d")
                            .font(.mono(11))
                            .foregroundColor(.statusDelay)
                    }
                }
            }
            .padding(14)
        }
    }
}
