import SwiftUI
import Combine

class AuthViewModel: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var currentUser: UserProfile? = nil
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    private let authKey = "btp_auth_user"

    init() {
        loadSession()
        if !isAuthenticated {
            login(email: "profile@mail.com", password: "user1234")
        }
    }

    var userName: String { currentUser?.name ?? "User" }
    var userEmail: String { currentUser?.email ?? "" }
    var userInitials: String {
        let parts = (currentUser?.name ?? "U").components(separatedBy: " ")
        return parts.prefix(2).compactMap { $0.first }.map { String($0) }.joined().uppercased()
    }

    func login(email: String, password: String) {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields."
            return
        }
        isLoading = true
        errorMessage = nil
        // Simulate network
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isLoading = false
            if email.lowercased() == "demo@buildtimepro.com" && password == "demo123" {
                self?.authenticateAs(UserProfile(name: "Demo User", email: email))
            } else if password.count >= 6 {
                self?.authenticateAs(UserProfile(name: self?.nameFromEmail(email) ?? "User", email: email))
            } else {
                self?.errorMessage = "Invalid credentials. Try demo@buildtimepro.com / demo123"
            }
        }
    }

    func loginDemo() {
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            self?.isLoading = false
            self?.authenticateAs(UserProfile(name: "Demo User", email: "demo@buildtimepro.com"))
        }
    }

    func register(name: String, email: String, password: String) {
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            errorMessage = "Please fill in all fields."
            return
        }
        guard password.count >= 6 else {
            errorMessage = "Password must be at least 6 characters."
            return
        }
        guard email.contains("@") else {
            errorMessage = "Please enter a valid email address."
            return
        }
        isLoading = true
        errorMessage = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isLoading = false
            self?.authenticateAs(UserProfile(name: name, email: email))
        }
    }

    func logout() {
        UserDefaults.standard.removeObject(forKey: authKey)
        withAnimation { isAuthenticated = false; currentUser = nil }
    }

    func updateProfile(name: String) {
        currentUser?.name = name
        saveSession()
    }

    func deleteAccount() {
        UserDefaults.standard.removeObject(forKey: authKey)
        UserDefaults.standard.removeObject(forKey: "btp_projects")
        UserDefaults.standard.removeObject(forKey: "btp_activity")
        UserDefaults.standard.removeObject(forKey: "btp_delays")
        withAnimation { isAuthenticated = false; currentUser = nil }
    }

    private func authenticateAs(_ user: UserProfile) {
        currentUser = user
        isAuthenticated = true
        saveSession()
    }

    private func saveSession() {
        if let data = try? JSONEncoder().encode(currentUser) { UserDefaults.standard.set(data, forKey: authKey) }
    }

    private func loadSession() {
        if let data = UserDefaults.standard.data(forKey: authKey),
           let user = try? JSONDecoder().decode(UserProfile.self, from: data) {
            currentUser = user
            isAuthenticated = true
        }
    }

    private func nameFromEmail(_ email: String) -> String {
        let local = email.components(separatedBy: "@").first ?? "User"
        return local.replacingOccurrences(of: ".", with: " ").capitalized
    }
}

struct UserProfile: Codable {
    var id: UUID = UUID()
    var name: String
    var email: String
}
