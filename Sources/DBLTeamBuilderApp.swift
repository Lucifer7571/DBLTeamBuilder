import SwiftUI

@main
struct DBLTeamBuilderApp: App {
    @StateObject private var store = CharacterStore()
    @StateObject private var netService = DBLegendsNetService()
    @StateObject private var router = AppRouter()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            TeamBuilderView()
                .environmentObject(store)
                .environmentObject(netService)
                .environmentObject(router)
                .preferredColorScheme(.dark)
                .tint(Color(red: 1.0, green: 0.62, blue: 0.15))
                .onOpenURL { url in
                    router.handle(url: url, store: store)
                }
                .onAppear {
                    router.consumeHUDFlagIfNeeded()
                }
                .onChange(of: scenePhase) { phase in
                    if phase == .active { router.consumeHUDFlagIfNeeded() }
                }
                .onReceive(NotificationCenter.default.publisher(for: .dblOpenHUD)) { _ in
                    router.consumeHUDFlagIfNeeded()
                    router.showHUD = true
                }
        }
    }
}

/// Gère les liens dblteambuilder:// et le drapeau posé par les App Intents.
@MainActor
final class AppRouter: ObservableObject {
    @Published var showHUD = false
    @Published var linkMessage: String?
    /// Déclenché depuis le scanner : construire la meilleure équipe depuis Ma Box.
    @Published var pendingAutoBuildFromBox = false

    func handle(url: URL, store: CharacterStore) {
        guard url.scheme?.lowercased() == "dblteambuilder" else { return }
        let host = (url.host ?? "").lowercased()
        if host == "team" {
            let name = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "name" })?.value
            if let name = name, !name.isEmpty {
                if store.selectTeam(named: name) {
                    linkMessage = nil
                } else {
                    linkMessage = "Équipe « \(name) » introuvable."
                }
            }
            showHUD = true
        } else if host == "open-hud" || host.isEmpty {
            showHUD = true
        }
    }

    func consumeHUDFlagIfNeeded() {
        if UserDefaults.standard.bool(forKey: TeamPersistence.hudFlagKey) {
            UserDefaults.standard.set(false, forKey: TeamPersistence.hudFlagKey)
            showHUD = true
        }
    }
}
