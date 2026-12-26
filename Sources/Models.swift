import Foundation
import SwiftUI

// MARK: - Élément (couleur)

/// Couleur d'un personnage Dragon Ball Legends.
enum ElementType: String, Codable, CaseIterable, Identifiable, Hashable {
    case red, yellow, purple, green, blue, light, dark

    var id: String { rawValue }

    /// Nom affiché en français.
    var displayName: String {
        switch self {
        case .red: return "Rouge"
        case .yellow: return "Jaune"
        case .purple: return "Violet"
        case .green: return "Vert"
        case .blue: return "Bleu"
        case .light: return "Lumière"
        case .dark: return "Ténèbres"
        }
    }

    /// Abréviation utilisée dans le jeu (RED, YEL, PUR, GRN, BLU, LGT, DRK).
    var shortName: String {
        switch self {
        case .red: return "RED"
        case .yellow: return "YEL"
        case .purple: return "PUR"
        case .green: return "GRN"
        case .blue: return "BLU"
        case .light: return "LGT"
        case .dark: return "DRK"
        }
    }

    var color: Color {
        switch self {
        case .red: return Color(red: 0.90, green: 0.20, blue: 0.22)
        case .yellow: return Color(red: 0.98, green: 0.80, blue: 0.16)
        case .purple: return Color(red: 0.62, green: 0.32, blue: 0.90)
        case .green: return Color(red: 0.22, green: 0.74, blue: 0.36)
        case .blue: return Color(red: 0.20, green: 0.52, blue: 0.96)
        case .light: return Color(red: 0.95, green: 0.93, blue: 0.80)
        case .dark: return Color(red: 0.45, green: 0.36, blue: 0.58)
        }
    }

    /// Les 5 couleurs principales du cycle RED > YEL > PUR > GRN > BLU > RED.
    static let mainColors: [ElementType] = [.red, .yellow, .purple, .green, .blue]

    var isMainColor: Bool { ElementType.mainColors.contains(self) }

    /// Couleur contre laquelle cet élément a l'avantage.
    var strongAgainst: ElementType? {
        switch self {
        case .red: return .yellow
        case .yellow: return .purple
        case .purple: return .green
        case .green: return .blue
        case .blue: return .red
        case .light: return .dark
        case .dark: return .light
        }
    }

    /// Couleur qui a l'avantage contre cet élément.
    var weakAgainst: ElementType? {
        switch self {
        case .red: return .blue
        case .yellow: return .red
        case .purple: return .yellow
        case .green: return .purple
        case .blue: return .green
        case .light: return .dark
        case .dark: return .light
        }
    }
}

// MARK: - Rareté

enum Rarity: String, Codable, CaseIterable, Identifiable, Hashable {
    /// LEGEND (LR) : rareté sommet ajoutée le 11 février 2026, distincte de LL et ULTRA.
    case legend, ultra, legendsLimited, sparking, extreme, hero

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .legend: return "LEGEND (LR)"
        case .ultra: return "ULTRA"
        case .legendsLimited: return "Legends Limited"
        case .sparking: return "Sparking"
        case .extreme: return "Extreme"
        case .hero: return "Hero"
        }
    }

    var shortName: String {
        switch self {
        case .legend: return "LR"
        case .ultra: return "UL"
        case .legendsLimited: return "LL"
        case .sparking: return "SP"
        case .extreme: return "EX"
        case .hero: return "HE"
        }
    }

    /// Plus petit = plus rare / plus prioritaire (LR au-dessus d'ULTRA).
    var sortPriority: Int {
        switch self {
        case .legend: return 0
        case .ultra: return 1
        case .legendsLimited: return 2
        case .sparking: return 3
        case .extreme: return 4
        case .hero: return 5
        }
    }

    var color: Color {
        switch self {
        case .legend: return Color(red: 0.98, green: 0.42, blue: 0.18)
        case .ultra: return Color(red: 0.95, green: 0.35, blue: 0.75)
        case .legendsLimited: return Color(red: 0.98, green: 0.72, blue: 0.20)
        case .sparking: return Color(red: 0.55, green: 0.80, blue: 1.00)
        case .extreme: return Color(red: 0.70, green: 0.70, blue: 0.75)
        case .hero: return Color(red: 0.45, green: 0.85, blue: 0.55)
        }
    }

    var isTopTier: Bool { self == .legend || self == .ultra }
}

// MARK: - Style de combat

enum BattleStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case melee, ranged, defense, support

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .melee: return "Melee"
        case .ranged: return "Ranged"
        case .defense: return "Defense"
        case .support: return "Support"
        }
    }

    var iconName: String {
        switch self {
        case .melee: return "figure.martial.arts"
        case .ranged: return "bolt.fill"
        case .defense: return "shield.fill"
        case .support: return "cross.case.fill"
        }
    }
}

// MARK: - Bonus de stats

/// Bonus de statistiques en pourcentage (ex. 35 = +35 %).
struct StatBuff: Codable, Hashable {
    var strikeAttack: Double
    var blastAttack: Double
    var strikeDefense: Double
    var blastDefense: Double
    var maxHealth: Double
    var critical: Double

    init(strikeAttack: Double = 0,
         blastAttack: Double = 0,
         strikeDefense: Double = 0,
         blastDefense: Double = 0,
         maxHealth: Double = 0,
         critical: Double = 0) {
        self.strikeAttack = strikeAttack
        self.blastAttack = blastAttack
        self.strikeDefense = strikeDefense
        self.blastDefense = blastDefense
        self.maxHealth = maxHealth
        self.critical = critical
    }

    static let zero = StatBuff()

    static func + (lhs: StatBuff, rhs: StatBuff) -> StatBuff {
        StatBuff(strikeAttack: lhs.strikeAttack + rhs.strikeAttack,
                 blastAttack: lhs.blastAttack + rhs.blastAttack,
                 strikeDefense: lhs.strikeDefense + rhs.strikeDefense,
                 blastDefense: lhs.blastDefense + rhs.blastDefense,
                 maxHealth: lhs.maxHealth + rhs.maxHealth,
                 critical: lhs.critical + rhs.critical)
    }

    static func += (lhs: inout StatBuff, rhs: StatBuff) {
        lhs = lhs + rhs
    }

    /// Somme des cinq statistiques principales (hors Critical).
    var mainTotal: Double {
        strikeAttack + blastAttack + strikeDefense + blastDefense + maxHealth
    }

    var isZero: Bool { mainTotal == 0 && critical == 0 }

    var grantsHealth: Bool { maxHealth > 0 }

    /// Lignes lisibles, ex. "+35% Strike Attack".
    var lines: [String] {
        var result: [String] = []
        func add(_ value: Double, _ label: String) {
            if value != 0 { result.append("\(formatPercent(value)) \(label)") }
        }
        add(strikeAttack, "Strike Attack")
        add(blastAttack, "Blast Attack")
        add(strikeDefense, "Strike Defense")
        add(blastDefense, "Blast Defense")
        add(maxHealth, "Max Health")
        add(critical, "Critical")
        return result
    }

    var summary: String {
        let l = lines
        return l.isEmpty ? "Aucun bonus" : l.joined(separator: " · ")
    }
}

/// Formate un pourcentage : 35 -> "+35%", 32.5 -> "+32.5%".
func formatPercent(_ value: Double) -> String {
    let sign = value > 0 ? "+" : ""
    if value.rounded() == value {
        return "\(sign)\(Int(value))%"
    }
    return sign + String(format: "%.1f", value) + "%"
}

// MARK: - Capacités

/// Capacité Z : s'applique aux coéquipiers possédant au moins un des tags ciblés.
struct ZAbility: Codable, Hashable {
    var targetTags: [String]
    /// Cibles par couleur, ex. la Capacité Z de Hit (PUR ou RED).
    var targetElements: [ElementType]?
    var buffs: StatBuff
    var description: String

    init(targetTags: [String], buffs: StatBuff, description: String = "", targetElements: [ElementType]? = nil) {
        self.targetTags = targetTags
        self.targetElements = targetElements
        self.buffs = buffs
        self.description = description.isEmpty
            ? "\(buffs.summary) pour \((targetTags + (targetElements ?? []).map(\.shortName)).joined(separator: " ou "))"
            : description
    }

    func applies(to character: DBLCharacter) -> Bool {
        if SynergyEngine.tagsIntersect(character.tags, targetTags) { return true }
        if let targetElements, targetElements.contains(character.element) { return true }
        return false
    }
}

/// Capacité Zenkai : s'applique uniquement aux coéquipiers ayant À LA FOIS
/// l'élément ciblé ET le tag ciblé.
struct ZenkaiAbility: Codable, Hashable {
    var targetElement: ElementType
    var targetTag: String
    /// Certaines Capacités Zenkai ciblent une rareté (ex. Raditz : BLU + EXTREME) au lieu d'un tag.
    var targetRarity: Rarity?
    var buffs: StatBuff
    var description: String

    init(targetElement: ElementType, targetTag: String, buffs: StatBuff, description: String = "", targetRarity: Rarity? = nil) {
        self.targetElement = targetElement
        self.targetTag = targetTag
        self.targetRarity = targetRarity
        self.buffs = buffs
        self.description = description.isEmpty
            ? "\(buffs.summary) pour \(targetElement.shortName) + \(targetTag.isEmpty ? (targetRarity?.shortName ?? "") : targetTag)"
            : description
    }

    func applies(to character: DBLCharacter) -> Bool {
        guard character.element == targetElement else { return false }
        if let targetRarity { return character.rarity == targetRarity }
        guard !targetTag.isEmpty else { return false }
        return character.hasTag(targetTag)
    }
}

// MARK: - Personnage

struct DBLCharacter: Identifiable, Codable, Hashable {
    var id: String
    var code: String
    var name: String
    var rarity: Rarity
    var element: ElementType
    var style: BattleStyle
    var tags: [String]
    var zAbility: ZAbility
    var zenkaiAbility: ZenkaiAbility?
    var ultraAbilityTag: String?
    var recommendedEquips: [String]
    var isCustom: Bool
    /// Identifiant dblegends.net, si connu.
    var dblegendsId: Int?
    /// URL HTTPS vérifiée du portrait (`/assets/card_icons/...webp`).
    var imageURL: String?

    init(id: String,
         code: String,
         name: String,
         rarity: Rarity,
         element: ElementType,
         style: BattleStyle,
         tags: [String],
         zAbility: ZAbility,
         zenkaiAbility: ZenkaiAbility? = nil,
         ultraAbilityTag: String? = nil,
         recommendedEquips: [String] = [],
         isCustom: Bool = false,
         dblegendsId: Int? = nil,
         imageURL: String? = nil) {
        self.id = id
        self.code = code
        self.name = name
        self.rarity = rarity
        self.element = element
        self.style = style
        self.tags = tags
        self.zAbility = zAbility
        self.zenkaiAbility = zenkaiAbility
        self.ultraAbilityTag = ultraAbilityTag
        self.recommendedEquips = recommendedEquips
        self.isCustom = isCustom
        self.dblegendsId = dblegendsId
        self.imageURL = imageURL
    }

    var portraitURL: String? { imageURL }

    /// Vrai si le personnage possède ce tag (comparaison insensible à la casse).
    func hasTag(_ tag: String) -> Bool {
        let needle = Self.canonicalTag(tag)
        if tags.contains(where: { Self.canonicalTag($0) == needle }) { return true }
        if Self.canonicalTag(code) == needle { return true }
        return false
    }

    static func canonicalTag(_ tag: String) -> String {
        let raw = tag.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch raw {
        case "movies", "sagas from the movies": return "movies"
        case "vegeta family", "vegeta clan": return "vegeta clan"
        case "majin buu saga", "majin buu saga (z)": return "majin buu saga"
        default: return raw
        }
    }

    /// Personnage "banc HP" : sa Capacité Z ou Zenkai donne du Max Health.
    var isHPBench: Bool {
        zAbility.buffs.grantsHealth || (zenkaiAbility?.buffs.grantsHealth ?? false)
    }

    var isZenkai: Bool { zenkaiAbility != nil }
}

// MARK: - Équipe sauvegardée

struct SavedTeam: Identifiable, Codable, Hashable {
    static let slotCount = 6

    var id: UUID
    /// Nom de l'équipe.
    var name: String
    /// Identifiant du Leader. Le Leader est toujours placé dans le slot 1.
    var leaderId: String?
    /// Jusqu'à 6 identifiants de personnages. Une chaîne vide "" représente un slot vide,
    /// ce qui permet de conserver la position des slots.
    var memberIds: [String]
    /// 6 slots × 3 équipements. Une chaîne vide "" représente un emplacement libre.
    var slotEquips: [[String]]
    var updatedAt: Date

    init(id: UUID = UUID(),
         name: String,
         leaderId: String? = nil,
         memberIds: [String] = [],
         slotEquips: [[String]] = [],
         updatedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.leaderId = leaderId
        self.memberIds = SavedTeam.normalized(memberIds)
        self.slotEquips = SavedTeam.normalizedEquips(slotEquips)
        self.updatedAt = updatedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, name, leaderId, memberIds, slotEquips, updatedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        leaderId = try c.decodeIfPresent(String.self, forKey: .leaderId)
        memberIds = SavedTeam.normalized(try c.decodeIfPresent([String].self, forKey: .memberIds) ?? [])
        slotEquips = SavedTeam.normalizedEquips(try c.decodeIfPresent([[String]].self, forKey: .slotEquips) ?? [])
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
    }

    /// Complète / tronque la liste pour obtenir exactement 6 slots.
    static func normalized(_ ids: [String]) -> [String] {
        var result = Array(ids.prefix(slotCount))
        while result.count < slotCount { result.append("") }
        return result
    }

    /// Slots sous forme d'optionnels (nil = vide).
    var slots: [String?] {
        SavedTeam.normalized(memberIds).map { $0.isEmpty ? nil : $0 }
    }

    var filledCount: Int { slots.compactMap { $0 }.count }

    var isEmpty: Bool { filledCount == 0 }

    static let equipSlotCount = 3

    /// Complète / tronque pour obtenir 6 slots de 3 équipements.
    static func normalizedEquips(_ raw: [[String]]) -> [[String]] {
        var result = Array(raw.prefix(slotCount)).map { row -> [String] in
            var ids = Array(row.prefix(equipSlotCount))
            while ids.count < equipSlotCount { ids.append("") }
            return ids
        }
        while result.count < slotCount {
            result.append(Array(repeating: "", count: equipSlotCount))
        }
        return result
    }

    func equips(at slot: Int) -> [String] {
        let all = SavedTeam.normalizedEquips(slotEquips)
        guard all.indices.contains(slot) else { return Array(repeating: "", count: SavedTeam.equipSlotCount) }
        return all[slot]
    }
}
