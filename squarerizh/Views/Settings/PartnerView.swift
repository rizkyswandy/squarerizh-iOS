//
//  PartnerView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 05/03/26.
//

import SwiftUI
import os

struct PartnerView: View {
    @EnvironmentObject var apiService: APIService
    @State private var email = ""
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
    @State private var showDisconnectConfirmation = false

    var body: some View {
        List {
            switch apiService.partnerConnection?.status {
            case .none?, nil:
                noPartnerSection
            case .pendingSent:
                pendingSentSection
            case .pendingReceived:
                pendingReceivedSection
            case .connected:
                connectedSection
            }
        }
        .navigationTitle("Partner")
        .alert("Error", isPresented: $showError) {
            Button("OK") { }
        } message: {
            Text(errorMessage)
        }
        .confirmationDialog(
            "Disconnect from Partner",
            isPresented: $showDisconnectConfirmation,
            titleVisibility: .visible
        ) {
            Button("Disconnect", role: .destructive) {
                performAction { try await apiService.disconnectPartner() }
            }
        } message: {
            Text("Are you sure you want to disconnect from your partner? You'll need to reconnect to split bills together.")
        }
    }

    // MARK: - No Partner

    private var noPartnerSection: some View {
        Section {
            VStack(spacing: 16) {
                Image(systemName: "person.2.slash")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Partner Connected")
                    .font(.headline)
                Text("Enter your partner's email to send a connection request.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)

            TextField("Partner's email", text: $email)
                .textContentType(.emailAddress)
                .keyboardType(.emailAddress)
                .autocapitalization(.none)
                .disableAutocorrection(true)

            Button {
                performAction { try await apiService.sendPartnerRequest(email: email) }
            } label: {
                HStack {
                    Spacer()
                    if isLoading {
                        ProgressView()
                    } else {
                        Text("Send Request")
                    }
                    Spacer()
                }
            }
            .disabled(email.isEmpty || isLoading)
        }
    }

    // MARK: - Pending Sent

    private var pendingSentSection: some View {
        Section {
            VStack(spacing: 16) {
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange)
                Text("Request Sent")
                    .font(.headline)
                if let toEmail = apiService.partnerConnection?.request?.toEmail {
                    Text("Waiting for **\(toEmail)** to accept your request...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)

            Button(role: .destructive) {
                performAction { try await apiService.cancelPartnerRequest() }
            } label: {
                HStack {
                    Spacer()
                    if isLoading {
                        ProgressView()
                    } else {
                        Text("Cancel Request")
                    }
                    Spacer()
                }
            }
            .disabled(isLoading)
        }
    }

    // MARK: - Pending Received

    private var pendingReceivedSection: some View {
        Section {
            if let fromUser = apiService.partnerConnection?.request?.fromUser {
                VStack(spacing: 16) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 40))
                        .foregroundStyle(.blue)
                    Text("Partner Request")
                        .font(.headline)
                    Text("**\(fromUser.name)** (\(fromUser.email)) wants to connect with you.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)

                if let requestId = apiService.partnerConnection?.request?.id {
                    Button {
                        performAction { try await apiService.acceptPartnerRequest(requestId: requestId) }
                    } label: {
                        HStack {
                            Spacer()
                            if isLoading {
                                ProgressView()
                            } else {
                                Text("Accept")
                            }
                            Spacer()
                        }
                    }
                    .disabled(isLoading)

                    Button(role: .destructive) {
                        performAction { try await apiService.declinePartnerRequest(requestId: requestId) }
                    } label: {
                        HStack {
                            Spacer()
                            Text("Decline")
                            Spacer()
                        }
                    }
                    .disabled(isLoading)
                }
            }
        }
    }

    // MARK: - Connected

    private var connectedSection: some View {
        Group {
            if let partner = apiService.partnerConnection?.partner {
                Section("Your Partner") {
                    HStack(spacing: 12) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(partner.name)
                                .font(.headline)
                            Text(partner.email)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    Button(role: .destructive) {
                        showDisconnectConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Disconnect")
                            Spacer()
                        }
                    }
                    .disabled(isLoading)
                }
            }
        }
    }

    // MARK: - Helpers

    private func performAction(_ action: @escaping () async throws -> Void) {
        isLoading = true
        Task {
            do {
                try await action()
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

#Preview("No Partner") {
    NavigationView {
        PartnerView()
    }
    .environmentObject(APIService.shared)
}
