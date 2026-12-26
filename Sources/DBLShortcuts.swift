import AppIntents
import Foundation

// MARK: - Ouverture du HUD

/// Ouvre l'app directement sur le HUD rapide de l'équipe active.
/// À utiliser dans une automatisation Raccourcis « Quand Dragon Ball Legends est ouvert ».
struct OpenDBLTeamHUDIntent: AppIntent {
    static var title: LocalizedStringResource = "Ouvrir le HUD DBL Team Builder"
    static var description = IntentDescription("Ouvre le résumé compact de ton équipe active.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(true, forKey: TeamPersistence.hudFlagKey)
        NotificationCenter.default.post(name: .dblOpenHUD, object: nil)
        return .result()
    }
}

// MARK: - Résumé texte

/// Renvoie le résumé de l'équipe active sous forme de texte.
/// Dans Raccourcis, enchaîne avec « Afficher une notification » pour un bandeau.
struct GetActiveTeamSummaryIntent: AppIntent {
    static var title: LocalizedStringResource = "Résumé de l'équipe DBL active"
    static var description = IntentDescription("Donne le score de synergie et les membres de ton équipe active.")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let summary = SynergyEngine.textSummary(team: TeamPersistence.activeTeam(),
                                                characters: TeamPersistence.allCharacters())
        return .result(value: summary, dialog: IntentDialog(stringLiteral: summary))
    }
}

// MARK: - Raccourcis proposés

struct DBLAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenDBLTeamHUDIntent(),
            phrases: [
                "Ouvrir le HUD de \(.applicationName)",
                "Afficher mon équipe dans \(.applicationName)"
            ],
            shortTitle: "Ouvrir le HUD DBL",
            systemImageName: "rectangle.on.rectangle"
        )
        AppShortcut(
            intent: GetActiveTeamSummaryIntent(),
            phrases: [
                "Résumé de mon équipe dans \(.applicationName)",
                "Afficher le résumé de mon équipe DBL avec \(.applicationName)"
            ],
            shortTitle: "Résumé équipe DBL",
            systemImageName: "list.bullet.rectangle"
        )
    }
}

extension Notification.Name {
    static let dblOpenHUD = Notification.Name("dblteambuilder.openHUD.notification")
}
