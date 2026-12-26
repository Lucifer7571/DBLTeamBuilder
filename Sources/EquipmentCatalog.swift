import Foundation

// MARK: - Focus d'équipement

enum EquipFocus: String, Codable, Hashable, CaseIterable {
    case strike
    case blast
    case health
    case defense
    case critical
    case special
    case mixed

    var label: String {
        switch self {
        case .strike: return "Strike"
        case .blast: return "Blast"
        case .health: return "PV"
        case .defense: return "Défense"
        case .critical: return "Critical"
        case .special: return "Spéciale"
        case .mixed: return "Mixte"
        }
    }
}

enum EquipRank: String, Codable, Hashable {
    case unique, awakened, platinum, gold, other

    var score: Double {
        switch self {
        case .unique: return 40
        case .awakened: return 34
        case .platinum: return 26
        case .gold: return 16
        case .other: return 10
        }
    }

    var label: String {
        switch self {
        case .unique: return "Unique"
        case .awakened: return "Awakened"
        case .platinum: return "Platinum"
        case .gold: return "Gold"
        case .other: return "Équipement"
        }
    }

    static func from(name: String, rarityName: String, awakened: Bool) -> EquipRank {
        let blob = (name + " " + rarityName).lowercased()
        if awakened || blob.contains("awakened") || blob.contains("éveill") { return .awakened }
        if blob.contains("unique") { return .unique }
        if blob.contains("platinum") || blob.contains("platine") { return .platinum }
        if blob.contains("gold") || blob.contains("or ") { return .gold }
        return .other
    }
}

/// Équipement assignable (catalogue intégré ou objet synchronisé dblegends.net).
struct AssignableEquip: Identifiable, Hashable {
    var id: String
    var name: String
    var rank: EquipRank
    var focus: EquipFocus
    var requiredTags: [String]
    var requiredElements: [ElementType]
    var requiredRarities: [Rarity]
    var requiredCharacterIDs: [String]
    var requiredStyles: [BattleStyle]
    var source: String
    var imageURL: String?

    var conditionSummary: String {
        var parts: [String] = []
        if !requiredCharacterIDs.isEmpty { parts.append("personnage dédié") }
        if !requiredRarities.isEmpty { parts.append(requiredRarities.map(\.shortName).joined(separator: "/")) }
        if !requiredElements.isEmpty { parts.append(requiredElements.map(\.shortName).joined(separator: "/")) }
        if !requiredTags.isEmpty { parts.append(requiredTags.joined(separator: " + ")) }
        if !requiredStyles.isEmpty { parts.append(requiredStyles.map(\.displayName).joined(separator: "/")) }
        return parts.isEmpty ? "Tous les personnages" : parts.joined(separator: " · ")
    }
}

// MARK: - Catalogue intégré (hors ligne)

enum EquipmentCatalog {

    static let builtIn: [AssignableEquip] = [
        eq("bi-awaken-saiyan-strike", "Awakened Saike Demon", .awakened, .strike, tags: ["Saiyan"]),
        eq("bi-awaken-fusion-blast", "Awakened Bond of Master and Disciple", .awakened, .blast, tags: ["Fusion Warrior"]),
        eq("bi-awaken-godki-mixed", "Awakened Godly Power", .awakened, .mixed, tags: ["God Ki"]),
        eq("bi-awaken-future-hp", "Awakened Hope!", .awakened, .health, tags: ["Future"]),
        eq("bi-awaken-movies-strike", "Awakened I'll Make You Regret That", .awakened, .strike, tags: ["Movies"]),
        eq("bi-plat-hp-any", "Platinum Healthy Body", .platinum, .health),
        eq("bi-plat-strike-any", "Platinum Ready for Battle", .platinum, .strike),
        eq("bi-plat-blast-any", "Platinum Time to Get Serious", .platinum, .blast),
        eq("bi-plat-def-any", "Platinum Unbreakable", .platinum, .defense),
        eq("bi-plat-crit-any", "Platinum Critical Strike", .platinum, .critical),
        eq("bi-gold-hp-any", "Gold Healthy Mind", .gold, .health),
        eq("bi-gold-strike-saiyan", "Gold Saiyan Pride", .gold, .strike, tags: ["Saiyan"]),
        eq("bi-gold-blast-hybrid", "Gold Hybrid Blood", .gold, .blast, tags: ["Hybrid Saiyan"]),
        eq("bi-gold-hp-regen", "Gold Regenerator", .gold, .health, tags: ["Regeneration"]),
        eq("bi-unique-goku-ui", "Unique Ultra Instinct Sign", .unique, .special, characters: ["ul-ui-sign-goku", "ll-ui-goku"]),
        eq("bi-unique-gogeta", "Unique Fusion Warrior Gogeta", .unique, .strike, characters: ["ul-ssj4-gogeta", "ll-gogeta-blue"]),
        eq("bi-unique-vegito", "Unique Potara Warrior", .unique, .mixed, tags: ["Potara"], rarities: [.legend, .ultra, .legendsLimited]),
        eq("bi-unique-legend-core", "Unique LEGEND Rising Core", .unique, .mixed, rarities: [.legend]),
        eq("bi-awaken-legend-hp", "Awakened LEGEND Vitality", .awakened, .health, rarities: [.legend, .ultra]),
        eq("bi-plat-red-strike", "Platinum RED Striker", .platinum, .strike, elements: [.red]),
        eq("bi-plat-blu-blast", "Platinum BLU Blaster", .platinum, .blast, elements: [.blue]),
        eq("bi-plat-grn-def", "Platinum GRN Guardian", .platinum, .defense, elements: [.green]),
        eq("bi-plat-yel-hp", "Platinum YEL Vitality", .platinum, .health, elements: [.yellow]),
        eq("bi-plat-pur-mixed", "Platinum PUR Warrior", .platinum, .mixed, elements: [.purple]),
        eq("bi-awaken-android", "Awakened Target: Goku", .awakened, .blast, tags: ["Android"]),
        eq("bi-awaken-rival", "Awakened Pride of Universe 11", .awakened, .strike, tags: ["Rival Universe"]),
        eq("bi-gold-support-hp", "Gold Protector of Allies", .gold, .health, styles: [.support, .defense]),
        eq("bi-plat-special-melee", "Platinum I'll Defeat You!", .platinum, .special, styles: [.melee]),
        eq("bi-plat-special-ranged", "Platinum Don't Think You Can Win!", .platinum, .special, styles: [.ranged]),
        eq("bi-awaken-son", "Awakened Son Family Bond", .awakened, .mixed, tags: ["Son Family"]),
        eq("bi-awaken-vegeta", "Awakened Prince's Pride", .awakened, .strike, tags: ["Vegeta Family"]),
        eq("bi-gold-girls", "Gold Unyielding Spirit", .gold, .health, tags: ["Girls"]),
        eq("bi-plat-gt", "Platinum GT Warrior", .platinum, .mixed, tags: ["GT"]),
        eq("bi-awaken-po", "Awakened Overwhelming Power", .awakened, .strike, tags: ["Powerful Opponent"])
    ]

    private static func eq(_ id: String,
                           _ name: String,
                           _ rank: EquipRank,
                           _ focus: EquipFocus,
                           tags: [String] = [],
                           elements: [ElementType] = [],
                           rarities: [Rarity] = [],
                           characters: [String] = [],
                           styles: [BattleStyle] = []) -> AssignableEquip {
        AssignableEquip(id: id, name: name, rank: rank, focus: focus,
                        requiredTags: tags, requiredElements: elements,
                        requiredRarities: rarities, requiredCharacterIDs: characters,
                        requiredStyles: styles, source: "Catalogue intégré", imageURL: nil)
    }

    static func canEquip(_ equip: AssignableEquip, character: DBLCharacter) -> Bool {
        if !equip.requiredCharacterIDs.isEmpty && !equip.requiredCharacterIDs.contains(character.id) {
            return false
        }
        if !equip.requiredRarities.isEmpty && !equip.requiredRarities.contains(character.rarity) {
            return false
        }
        if !equip.requiredElements.isEmpty && !equip.requiredElements.contains(character.element) {
            return false
        }
        if !equip.requiredStyles.isEmpty && !equip.requiredStyles.contains(character.style) {
            return false
        }
        if !equip.requiredTags.isEmpty && !equip.requiredTags.allSatisfy({ character.hasTag($0) }) {
            return false
        }
        return true
    }

    static func focus(from text: String) -> EquipFocus {
        let lower = text.lowercased()
        let strike = lower.contains("strike") || lower.contains("physique")
        let blast = lower.contains("blast") || lower.contains("énergie") || lower.contains("energie")
        let health = lower.contains("health") || lower.contains("vie") || lower.contains("hp")
        let defense = lower.contains("defense") || lower.contains("défense") || lower.contains("defence")
        let crit = lower.contains("critical") || lower.contains("critique")
        let special = lower.contains("special move") || lower.contains("ultimate") || lower.contains("spéciale")
        let hits = [strike, blast, health, defense, crit, special].filter { $0 }.count
        if hits >= 2 { return .mixed }
        if strike { return .strike }
        if blast { return .blast }
        if health { return .health }
        if defense { return .defense }
        if crit { return .critical }
        if special { return .special }
        return .mixed
    }

    /// Catalogue unifié : objets synchronisés + catalogue intégré (toujours disponible hors ligne).
    static func unified(cache: DBLegendsCache?) -> [AssignableEquip] {
        var items = builtIn
        guard let cache = cache else { return items }
        for net in cache.equipment {
            let blob = ([net.name, net.rarityName] + net.effects + net.conditionLabels.flatMap { $0 }).joined(separator: " ")
            items.append(AssignableEquip(
                id: "net-\(net.id)",
                name: net.name,
                rank: EquipRank.from(name: net.name, rarityName: net.rarityName, awakened: net.awakened),
                focus: focus(from: blob),
                requiredTags: [],
                requiredElements: [],
                requiredRarities: [],
                requiredCharacterIDs: [],
                requiredStyles: [],
                source: "dblegends.net",
                imageURL: net.imageURL
            ))
        }
        return items
    }

    static func compatible(for character: DBLCharacter, cache: DBLegendsCache?) -> [AssignableEquip] {
        var result = builtIn.filter { canEquip($0, character: character) }
        if let cache = cache {
            let net = EquipmentSynergy.compatibleEquipment(for: character, cache: cache, limit: 80)
            let mapped = unified(cache: cache).filter { item in
                item.id.hasPrefix("net-") && net.contains(where: { "net-\($0.id)" == item.id })
            }
            result.append(contentsOf: mapped)
        }
        return result
    }

    static func item(id: String, cache: DBLegendsCache?) -> AssignableEquip? {
        unified(cache: cache).first { $0.id == id }
    }

    /// Choisit jusqu'à 3 équipements distincts adaptés au rôle du personnage.
    static func pickThree(for character: DBLCharacter,
                          slot: Int,
                          cache: DBLegendsCache?) -> [AssignableEquip] {
        let pool = compatible(for: character, cache: cache)
        let ranked = pool.sorted { lhs, rhs in
            let ls = score(lhs, character: character, slot: slot)
            let rs = score(rhs, character: character, slot: slot)
            if ls != rs { return ls > rs }
            return lhs.id < rhs.id
        }
        var picked: [AssignableEquip] = []
        var used = Set<String>()
        for item in ranked {
            guard !used.contains(item.id) else { continue }
            guard item.id.hasPrefix("net-") || canEquip(item, character: character) else { continue }
            picked.append(item)
            used.insert(item.id)
            if picked.count == SavedTeam.equipSlotCount { break }
        }
        return picked
    }

    static func score(_ equip: AssignableEquip, character: DBLCharacter, slot: Int) -> Double {
        // Priorité 1 : Unique dédié au personnage, puis Unique / Platinum / Awakened.
        var value = equip.rank.score
        if !equip.requiredCharacterIDs.isEmpty && equip.requiredCharacterIDs.contains(character.id) {
            value += 50
        }
        switch equip.rank {
        case .unique: value += 18
        case .platinum, .awakened: value += 12
        case .gold: value += 4
        case .other: break
        }

        // Priorité 2 : adéquation au style de combat + bonus PV / offense / spéciale.
        let isBench = slot >= 3
        switch character.style {
        case .melee:
            if equip.focus == .strike { value += 22 }
            if equip.focus == .special { value += 14 }
            if equip.focus == .critical { value += 10 }
        case .ranged:
            if equip.focus == .blast { value += 22 }
            if equip.focus == .special { value += 14 }
            if equip.focus == .critical { value += 10 }
        case .defense:
            if equip.focus == .defense { value += 20 }
            if equip.focus == .health { value += 16 }
        case .support:
            if equip.focus == .health { value += 20 }
            if equip.focus == .defense { value += 12 }
        }
        if isBench && equip.focus == .health { value += 10 }
        if !isBench && (equip.focus == .strike || equip.focus == .blast) { value += 6 }
        if equip.focus == .mixed { value += 8 }
        if !equip.requiredTags.isEmpty { value += 5 }
        if equip.source == "dblegends.net" { value += 3 }
        return value
    }
}
