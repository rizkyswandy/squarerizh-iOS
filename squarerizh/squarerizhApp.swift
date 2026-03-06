//
//  squarerizhApp.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

@main
struct squarerizhApp: App {
    @StateObject private var apiService = APIService.shared

    @State private var showQuickCapture = false

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(apiService)
                .onOpenURL { url in
                    handleDeepLink(url)
                }
                .onAppear {
                    checkForQuickCapture()
                }
                .sheet(isPresented: $showQuickCapture) {
                    if apiService.isAuthenticated {
                        QuickCaptureView()
                            .environmentObject(apiService)
                    }
                }
        }
    }

    private func handleDeepLink(_ url: URL) {
        guard let scheme = url.scheme, scheme == "squarerizh" else { return }

        switch url.host {
        case "capture":
            showQuickCapture = true
        case "balance":
            break
        default:
            break
        }
    }

    private func checkForQuickCapture() {
        if UserDefaults.standard.bool(forKey: "shouldShowQuickCapture") {
            UserDefaults.standard.removeObject(forKey: "shouldShowQuickCapture")
            if apiService.isAuthenticated {
                showQuickCapture = true
            }
        }
    }
}
