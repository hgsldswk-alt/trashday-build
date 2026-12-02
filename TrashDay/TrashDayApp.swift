import StoreKit
import SwiftUI

@main
struct TrashDayApp: App {
    @StateObject private var store = TrashStore()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .task { await store.start() }
                .onChange(of: phase) { _, p in if p == .active { store.refresh() } }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: TrashStore
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        HomeView()
            .tint(Theme.teal)
            .sheet(item: $store.paywall) { f in PaywallView(feature: f) }
            .sheet(isPresented: $store.startupPaywall) { PaywallView(feature: nil) }
            .sheet(item: Binding(get: { store.milestone.map(MilestoneID.init) }, set: { store.milestone = $0?.id })) { m in
                MilestoneView(count: m.id)
            }
            .alert(store.notice ?? "", isPresented: Binding(get: { store.notice != nil }, set: { if !$0 { store.notice = nil } })) {
                Button(L.t("ok"), role: .cancel) {}
            }
            .onChange(of: store.askReview) { _, ask in
                if ask { requestReview(); store.askReview = false }
            }
    }
}

struct MilestoneID: Identifiable { let id: Int }

extension Premium: Identifiable { var id: String { rawValue } }
