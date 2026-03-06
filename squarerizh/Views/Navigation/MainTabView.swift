//
//  MainTabView.swift
//  squarerizh
//
//  Created by Rizky Azmi Swandy on 04/03/26.
//

import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem {
                    Image(systemName: "receipt")
                    Text("Bills")
                }

            SummaryView()
                .tabItem {
                    Image(systemName: "chart.bar")
                    Text("Summary")
                }

            BalanceDetailView()
                .tabItem {
                    Image(systemName: "scale.3d")
                    Text("Balance")
                }

            SettingsView()
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
        }
    }
}

#Preview {
    MainTabView()
        .environmentObject(APIService.shared)
}
