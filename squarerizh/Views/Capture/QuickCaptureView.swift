//
//  QuickCaptureView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI
import UIKit

struct QuickCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var apiService: APIService

    @State private var capturedImage: UIImage?
    @State private var currentStep: CaptureStep = .camera
    @State private var selectedPayer: String = ""
    @State private var isTreat = false
    @State private var isLoading = false
    @State private var errorMessage = ""
    @State private var showError = false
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

    enum CaptureStep {
        case camera
        case questions
        case processing
        case completed
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress indicator
                ProgressView(value: progressValue, total: 1.0)
                    .progressViewStyle(LinearProgressViewStyle())
                    .padding()

                // Content based on current step
                switch currentStep {
                case .camera:
                    cameraStep
                case .questions:
                    questionsStep
                case .processing:
                    processingStep
                case .completed:
                    completedStep
                }
            }
            .navigationTitle(navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $activeImageSource) { source in
                ImagePicker(selectedImage: $capturedImage, sourceType: source.uiType)
            }
            .alert("Error", isPresented: $showError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
            .onAppear {
                selectedPayer = currentUserName
            }
        }
    }

    private var progressValue: Double {
        switch currentStep {
        case .camera: return 0.25
        case .questions: return 0.5
        case .processing: return 0.75
        case .completed: return 1.0
        }
    }

    private var navigationTitle: String {
        switch currentStep {
        case .camera: return "Take Photo"
        case .questions: return "Bill Details"
        case .processing: return "Processing"
        case .completed: return "Done"
        }
    }

    // MARK: - Camera Step

    private var cameraStep: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.blue)

                Text("Quick Bill Capture")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Take a photo of the receipt to get started")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if let capturedImage = capturedImage {
                Image(uiImage: capturedImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 200)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.blue, lineWidth: 2)
                    )

                HStack(spacing: 16) {
                    Button("Retake") {
                        self.capturedImage = nil
                        activeImageSource = .camera
                    }
                    .foregroundStyle(.blue)

                    Button("Continue") {
                        withAnimation {
                            currentStep = .questions
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                Button(action: {
                    activeImageSource = .camera
                }) {
                    HStack {
                        Image(systemName: "camera.fill")
                        Text("Take Photo")
                    }
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                }
            }

            Spacer()
        }
        .padding()
        .onAppear {
            // Auto-open camera if no image is captured yet
            if capturedImage == nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    activeImageSource = .camera
                }
            }
        }
        .onChange(of: capturedImage) { _, newImage in
            if newImage != nil {
                // Auto-advance to questions after capturing
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    withAnimation {
                        currentStep = .questions
                    }
                }
            }
        }
    }

    // MARK: - Questions Step

    private var questionsStep: some View {
        VStack(spacing: 20) {
            // Show captured image thumbnail
            if let capturedImage = capturedImage {
                HStack {
                    Image(uiImage: capturedImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 60)
                        .cornerRadius(8)

                    Text("Receipt captured")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Button("Change") {
                        currentStep = .camera
                    }
                    .font(.caption)
                    .foregroundStyle(.blue)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }

            // Paid by section
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Who paid for this?")
                        .font(.headline)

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

                // Treat toggle
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $isTreat) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("This is a treat")
                                .font(.subheadline)
                            Text("Won't be included in balance calculations")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(SwitchToggleStyle())
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }

            Spacer()

            // Continue button
            Button(action: submitBill) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    }
                    Text("Process Receipt")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(canSubmit ? Color.blue : Color.gray)
                .foregroundStyle(.white)
                .cornerRadius(12)
            }
            .disabled(!canSubmit || isLoading)
        }
        .padding()
    }

    // MARK: - Processing Step

    private var processingStep: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                    .scaleEffect(1.5)

                Text("Processing Receipt")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("Using AI to extract bill details...")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Spacer()
        }
        .padding()
    }

    // MARK: - Completed Step

    private var completedStep: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(.green)

                Text("Bill Added!")
                    .font(.title)
                    .fontWeight(.bold)

                Text("Your receipt has been processed and added to your bills")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 12) {
                Button("View Bill Details") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)

                Button("Add Another Bill") {
                    capturedImage = nil
                    currentStep = .camera
                    selectedPayer = currentUserName
                    isTreat = false
                }
                .foregroundStyle(.blue)
                .frame(maxWidth: .infinity)

                Button("Done") {
                    dismiss()
                }
                .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding()
    }

    // MARK: - Helper Properties

    private var canSubmit: Bool {
        capturedImage != nil && !selectedPayer.isEmpty
    }

    // MARK: - Methods

    private func submitBill() {
        guard let image = capturedImage else { return }

        Task {
            await MainActor.run {
                withAnimation {
                    currentStep = .processing
                }
                isLoading = true
                errorMessage = ""
            }

            do {
                _ = try await apiService.createBill(
                    image: image,
                    paidBy: selectedPayer,
                    isTreat: isTreat
                )

                await MainActor.run {
                    withAnimation {
                        currentStep = .completed
                    }
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    currentStep = .questions
                    isLoading = false
                }
            }
        }
    }
}

#Preview {
    QuickCaptureView()
        .environmentObject(APIService.shared)
}
