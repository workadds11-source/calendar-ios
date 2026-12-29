import SwiftUI

@main
struct CalendarApp: App {
    @StateObject private var store = CalendarStore()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .task { Notifications.request() }
        }
    }
}
