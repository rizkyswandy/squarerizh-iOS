//
//  ContentView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var apiService: APIService

    var body: some View {
        Group {
            if apiService.isAuthenticated {
                MainTabView()
            } else {
                AuthView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: apiService.isAuthenticated)
    }
}

#Preview {
    ContentView()
        .environmentObject(APIService.shared)
}
