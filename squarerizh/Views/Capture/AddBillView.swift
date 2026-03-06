//
//  AddBillView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI
import UIKit
import PhotosUI

struct AddBillView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var apiService: APIService

    let onBillSubmitted: (PendingUpload) -> Void

    @State private var selectedImage: UIImage?
    @State private var selectedPayer: String = ""
    @State private var isTreat = false
    @State private var activeImageSource: ImageSourceType?

    private var currentUserName: String {
        apiService.currentUser?.name ?? "Me"
    }

    private var partnerName: String? {
        guard apiService.partnerConnection?.status == .connected,
              let partner = apiService.partnerConnection?.partner else {
            return nil
        }
        return partner.name
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Image Section
                VStack(spacing: 16) {
                    Text("Receipt Image")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if let selectedImage = selectedImage {
                        Image(uiImage: selectedImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(maxHeight: 200)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color.blue, lineWidth: 2)
                            )
                    } else {
                        VStack(spacing: 12) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.secondary)

                            Text("Take a photo of your receipt")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(height: 150)
                        .frame(maxWidth: .infinity)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    }

                    HStack(spacing: 12) {
                        Button(action: {
                            activeImageSource = .camera
                        }) {
                            HStack {
                                Image(systemName: "camera")
                                Text("Camera")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                        }

                        Button(action: {
                            activeImageSource = .photoLibrary
                        }) {
                            HStack {
                                Image(systemName: "photo")
                                Text("Library")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .foregroundStyle(.blue)
                            .cornerRadius(8)
                        }
                    }
                }

                // Bill Details Section
                VStack(spacing: 16) {
                    Text("Bill Details")
                        .font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Paid by")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if let partnerName = partnerName {
                            // User has a connected partner — show picker
                            Picker("Paid by", selection: $selectedPayer) {
                                Text(currentUserName).tag(currentUserName)
                                Text(partnerName).tag(partnerName)
                            }
                            .pickerStyle(.segmented)
                        } else {
                            // No partner — show current user as the only option
                            HStack {
                                Image(systemName: "person.fill")
                                    .foregroundStyle(.blue)
                                Text(currentUserName)
                                    .fontWeight(.medium)
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.blue)
                            }
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(10)
                        }
                    }

                    Toggle("This is a treat", isOn: $isTreat)
                        .font(.subheadline)

                    if isTreat {
                        Text("Treats won't be included in balance calculations")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    }
                }

                Spacer()

                // Submit Button
                Button(action: submitBill) {
                    Text("Process Receipt")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(canSubmit ? Color.blue : Color.gray)
                        .foregroundStyle(.white)
                        .cornerRadius(10)
                }
                .disabled(!canSubmit)
            }
            .padding()
            .navigationTitle("Add Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $activeImageSource) { source in
                ImagePicker(selectedImage: $selectedImage, sourceType: source.uiType)
            }
            .onAppear {
                selectedPayer = currentUserName
            }
        }
    }

    private var canSubmit: Bool {
        selectedImage != nil && !selectedPayer.isEmpty
    }

    private func submitBill() {
        guard let image = selectedImage else { return }
        let pending = PendingUpload(image: image, paidBy: selectedPayer, isTreat: isTreat)
        onBillSubmitted(pending)
        dismiss()
    }
}

#Preview {
    AddBillView(onBillSubmitted: { _ in })
        .environmentObject(APIService.shared)
}
