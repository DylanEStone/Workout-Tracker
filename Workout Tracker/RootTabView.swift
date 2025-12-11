import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem {
                    Label("Today", systemImage: "calendar")
                }

            RoutinesView()
                .tabItem {
                    Label("Routines", systemImage: "list.bullet.rectangle")
                }

            HistoryView()
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
        }
        .task {
            // Ask for notification permission once when the tab view appears
            await NotificationManager.shared.requestAuthorization()
        }
    }
}

