import SwiftUI

struct RootView: View {
    @ObservedObject var store: AppStore

    var body: some View {
        TabView {
            ActivityListView(store: store)
                .tabItem {
                    Label("活动", systemImage: "checklist")
                }

            RecordBookListView(store: store)
                .tabItem {
                    Label("记录", systemImage: "tablecells")
                }
        }
        .tint(.blue)
    }
}
