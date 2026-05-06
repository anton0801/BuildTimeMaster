import SwiftUI

struct AuthView: View {
    @State private var showLogin = true

    var body: some View {
        ZStack {
            LinearGradient.bgGradient.ignoresSafeArea()
            if showLogin {
                LoginView(showLogin: $showLogin)
                    .transition(.asymmetric(insertion: .move(edge: .leading), removal: .move(edge: .leading)))
            } else {
                RegisterView(showLogin: $showLogin)
                    .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .trailing)))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: showLogin)
    }
}

struct LoginView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @EnvironmentObject var projectStore: ProjectStore
    @Binding var showLogin: Bool
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color.accentOrange.opacity(0.15)).frame(width: 80, height: 80)
                        Image(systemName: "clock.fill")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.accentOrange)
                    }
                    .padding(.top, 60)

                    Text("Welcome Back")
                        .font(.display(28))
                        .foregroundColor(.textPrimary)
                    Text("Sign in to your account")
                        .font(.body(15))
                        .foregroundColor(.textSecondary)
                }
                .padding(.bottom, 40)

                // Demo banner
                Button {
                    authVM.loginDemo()
                    projectStore.loadDemoData()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 20))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Try Demo Account")
                                .font(.heading(15))
                            Text("demo@buildtimepro.com / demo123")
                                .font(.caption(12))
                                .opacity(0.8)
                        }
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(colors: [Color.accentBlue, Color.accentBlueSoft], startPoint: .leading, endPoint: .trailing)
                            .cornerRadius(14)
                    )
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)

                // Divider
                HStack {
                    Rectangle().fill(Color.divider).frame(height: 1)
                    Text("or").font(.caption(13)).foregroundColor(.textInactive).padding(.horizontal, 12)
                    Rectangle().fill(Color.divider).frame(height: 1)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)

                // Form
                VStack(spacing: 16) {
                    BTPTextField(placeholder: "Email", text: $email, icon: "envelope")
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)

                    HStack {
                        if showPassword {
                            TextField("", text: $password)
                                .placeholder(when: password.isEmpty) { Text("Password").foregroundColor(.textInactive) }
                                .foregroundColor(.textPrimary)
                                .font(.body(16))
                        } else {
                            SecureField("", text: $password)
                                .placeholder(when: password.isEmpty) { Text("Password").foregroundColor(.textInactive) }
                                .foregroundColor(.textPrimary)
                                .font(.body(16))
                        }
                        Button { showPassword.toggle() } label: {
                            Image(systemName: showPassword ? "eye.slash" : "eye")
                                .foregroundColor(.textInactive)
                        }
                        Image(systemName: "lock").foregroundColor(.textInactive).font(.system(size: 16))
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 52)
                    .background(Color.cardPrimary.cornerRadius(12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))

                    if let err = authVM.errorMessage {
                        Text(err).font(.caption(13)).foregroundColor(.statusDelay)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 24)

                PrimaryButton("Sign In", icon: "arrow.right", isLoading: authVM.isLoading) {
                    authVM.login(email: email, password: password)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Button {
                    withAnimation { showLogin = false }
                } label: {
                    HStack(spacing: 4) {
                        Text("Don't have an account?").foregroundColor(.textSecondary)
                        Text("Sign Up").foregroundColor(.accentOrange).fontWeight(.semibold)
                    }
                    .font(.body(15))
                }
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
        }
    }
}

struct RegisterView: View {
    @EnvironmentObject var authVM: AuthViewModel
    @Binding var showLogin: Bool
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color.accentOrange.opacity(0.15)).frame(width: 80, height: 80)
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(.accentOrange)
                    }
                    .padding(.top, 60)

                    Text("Create Account")
                        .font(.display(28))
                        .foregroundColor(.textPrimary)
                    Text("Start managing your projects")
                        .font(.body(15))
                        .foregroundColor(.textSecondary)
                }
                .padding(.bottom, 40)

                VStack(spacing: 16) {
                    BTPTextField(placeholder: "Full Name", text: $name, icon: "person")
                    BTPTextField(placeholder: "Email", text: $email, icon: "envelope")
                        .keyboardType(.emailAddress).autocapitalization(.none)
                    SecureField("", text: $password)
                        .placeholder(when: password.isEmpty) { Text("Password (min. 6 chars)").foregroundColor(.textInactive) }
                        .foregroundColor(.textPrimary).font(.body(16))
                        .padding(.horizontal, 16).frame(height: 52)
                        .background(Color.cardPrimary.cornerRadius(12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.divider, lineWidth: 1))

                    if let err = authVM.errorMessage {
                        Text(err).font(.caption(13)).foregroundColor(.statusDelay)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 24)

                PrimaryButton("Create Account", icon: "checkmark", isLoading: authVM.isLoading) {
                    authVM.register(name: name, email: email, password: password)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)

                Button {
                    withAnimation { showLogin = true }
                } label: {
                    HStack(spacing: 4) {
                        Text("Already have an account?").foregroundColor(.textSecondary)
                        Text("Sign In").foregroundColor(.accentOrange).fontWeight(.semibold)
                    }
                    .font(.body(15))
                }
                .padding(.top, 20)
                .padding(.bottom, 40)
            }
        }
    }
}
