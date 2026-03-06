//
//  AuthView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct AuthView: View {
    @EnvironmentObject var apiService: APIService
    @State private var isLoginMode = true
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Logo/Title
                VStack(spacing: 8) {
                    Image(systemName: "receipt")
                        .font(.system(size: 60))
                        .foregroundStyle(.blue)

                    Text("Squarerizh")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Track bills with your partner")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 40)

                Spacer()

                // Form
                VStack(spacing: 16) {
                    if !isLoginMode {
                        TextField("Name", text: $name)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .textContentType(.name)
                            .autocorrectionDisabled()
                    }

                    TextField("Email", text: $email)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)

                    SecureField("Password", text: $password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .textContentType(isLoginMode ? .password : .newPassword)

                    Button(action: authenticate) {
                        HStack {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text(isLoginMode ? "Sign In" : "Sign Up")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(isLoading || email.isEmpty || password.isEmpty || (!isLoginMode && name.isEmpty))
                }
                .padding(.horizontal)

                // Toggle between login/register
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        isLoginMode.toggle()
                    }
                }) {
                    HStack {
                        Text(isLoginMode ? "Don't have an account?" : "Already have an account?")
                            .foregroundStyle(.secondary)
                        Text(isLoginMode ? "Sign Up" : "Sign In")
                            .fontWeight(.semibold)
                            .foregroundStyle(.blue)
                    }
                }

                Spacer()
            }
            .navigationBarHidden(true)
        }
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
    }

    private func authenticate() {
        Task {
            await MainActor.run {
                isLoading = true
                errorMessage = ""
            }

            do {
                if isLoginMode {
                    _ = try await apiService.login(email: email, password: password)
                } else {
                    _ = try await apiService.register(email: email, password: password, name: name)
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }

            await MainActor.run {
                isLoading = false
            }
        }
    }
}

#Preview {
    AuthView()
        .environmentObject(APIService.shared)
}
