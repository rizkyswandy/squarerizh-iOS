//
//  SettingsView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 05/03/26.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var apiService: APIService

    var body: some View {
        NavigationView {
            List {
                Section("Account") {
                    if let user = apiService.currentUser {
                        HStack {
                            Image(systemName: "person.circle.fill")
                                .font(.title)
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.name)
                                    .font(.headline)
                                Text(user.email)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Partner") {
                    NavigationLink {
                        PartnerView()
                    } label: {
                        HStack {
                            Label("Partner Connection", systemImage: "person.2")
                            Spacer()
                            partnerStatusBadge
                        }
                    }
                }

                Section {
                    Button(role: .destructive) {
                        apiService.logout()
                    } label: {
                        HStack {
                            Spacer()
                            Text("Logout")
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Settings")
            .task {
                try? await apiService.getPartnerStatus()
            }
        }
    }

    @ViewBuilder
    private var partnerStatusBadge: some View {
        switch apiService.partnerConnection?.status {
        case .connected:
            Text("Connected")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.green.opacity(0.15))
                .foregroundStyle(.green)
                .cornerRadius(4)
        case .pendingSent:
            Text("Pending")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.orange.opacity(0.15))
                .foregroundStyle(.orange)
                .cornerRadius(4)
        case .pendingReceived:
            Text("Action Needed")
                .font(.caption)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(.red.opacity(0.15))
                .foregroundStyle(.red)
                .cornerRadius(4)
        default:
            Text("Not Connected")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(APIService.shared)
}
