import Foundation

// MARK: - Résultats du moteur

enum BuffKind: String, Hashable {
    case zAbility
    case zenkai

    var label: String {
        switch self {
        case .zAbility: return "Capacité Z"
        case .zenkai: return "Zenkai"
        }
    }
}

/// Un bonus reçu par un personnage, venant d'un coéquipier.
struct ReceivedBuff: Identifiable, Hashable {
    let id: String
    let sourceId: String
    let sourceName: String
    let kind: BuffKind
    let buffs: StatBuff
    /// Explication en français (ex. "Leader : ignore les tags").
    let reason: String
}

/// État de la Power Resonance (Ultra Ability) d'un personnage ULTRA.
struct UltraResonance: Hashable {
    let tag: String
    let isLeader: Bool
    /// Nombre de membres de l'équipe (les 6 slots) possédant le tag.
    let matchingMembers: Int

    var summary: String {
        if isLeader {
            return "Power Resonance (\(tag)) : Leader → bonus complet (+30% dégâts infligés, +30% récup. Ki, valeurs typiques)."
        }
        return "Power Resonance (\(tag)) : ×\(matchingMembers) membre(s) avec le tag (≈ +5% par membre, valeurs typiques)."
    }
}

/// Détail des bonus reçus par un personnage.
struct CharacterBreakdown: Identifiable, Hashable {
    let slotIndex: Int
    let character: DBLCharacter
    let isLeader: Bool
    let total: StatBuff
    let zAbilityCount: Int
    let zenkaiCount: Int
    let sources: [ReceivedBuff]
    let ultraResonance: UltraResonance?

    var id: String { "\(slotIndex)-\(character.id)" }
}

struct TagCount: Identifiable, Hashable {
    let tag: String
    let count: Int
    var id: String { tag }
}

/// Résumé global de l'équipe.
struct TeamAnalysis: Hashable {
    let memberCount: Int
    /// Score de synergie de 0 à 100.
    let synergyScore: Int
    /// Bonus de Capacité approximatif façon DBL (somme des % reçus par tous les membres).
    let abilityBonus: Double
    /// Moyenne des % reçus par membre.
    let averageBonusPerMember: Double
    let coveredElements: [ElementType]
    let missingElements: [ElementType]
    let dominantTags: [TagCount]
    let hasHPBench: Bool
    let hpBenchNames: [String]
    let recommendations: [String]
    let breakdowns: [CharacterBreakdown]
    /// Notes de matchup par couleur présente dans l'équipe.
    let matchupNotes: [String]

    static let empty = TeamAnalysis(memberCount: 0, synergyScore: 0, abilityBonus: 0, averageBonusPerMember: 0,
                                    coveredElements: [], missingElements: ElementType.mainColors,
                                    dominantTags: [], hasHPBench: false, hpBenchNames: [],
                                    recommendations: ["Ajoute des personnages pour analyser la synergie."],
                                    breakdowns: [], matchupNotes: [])
}

// MARK: - Moteur

enum SynergyEngine {

    static func sameTag(_ a: String, _ b: String) -> Bool {
        a.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            == b.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func tagsIntersect(_ tags: [String], _ targets: [String]) -> Bool {
        for t in tags {
            for target in targets where sameTag(t, target) { return true }
        }
        return false
    }

    /// Analyse une équipe. `slots` contient 6 entrées (nil = slot vide). Le slot 0 est le Leader.
    static func analyze(slots rawSlots: [DBLCharacter?]) -> TeamAnalysis {
        var slots = Array(rawSlots.prefix(SavedTeam.slotCount))
        while slots.count < SavedTeam.slotCount { slots.append(nil) }

        let filled: [(index: Int, character: DBLCharacter)] = slots.enumerated().compactMap { pair in
            guard let c = pair.element else { return nil }
            return (pair.offset, c)
        }
        guard !filled.isEmpty else { return .empty }

        let leader = slots[0]
        var breakdowns: [CharacterBreakdown] = []

        for receiver in filled {
            let receiverIsLeader = receiver.index == 0
            var total = StatBuff.zero
            var zCount = 0
            var zkCount = 0
            var sources: [ReceivedBuff] = []

            for source in filled where source.character.id != receiver.character.id {
                let sourceIsLeader = source.index == 0

                // --- Capacité Z ---
                let tagMatch = tagsIntersect(receiver.character.tags, source.character.zAbility.targetTags)
                // Règle du Leader : le Leader donne sa Capacité Z à tous ses coéquipiers sans
                // condition de tag, et reçoit celles de tous ses coéquipiers sans condition de tag.
                let leaderBypass = receiverIsLeader || sourceIsLeader
                if (tagMatch || leaderBypass) && !source.character.zAbility.buffs.isZero {
                    let reason: String
                    if tagMatch {
                        reason = "Tag commun"
                    } else if sourceIsLeader {
                        reason = "Donnée par le Leader (tags ignorés)"
                    } else {
                        reason = "Reçue par le Leader (tags ignorés)"
                    }
                    total += source.character.zAbility.buffs
                    zCount += 1
                    sources.append(ReceivedBuff(id: "z-\(receiver.index)-\(source.index)",
                                                sourceId: source.character.id,
                                                sourceName: source.character.name,
                                                kind: .zAbility,
                                                buffs: source.character.zAbility.buffs,
                                                reason: reason))
                }

                // --- Capacité Zenkai ---
                // Conditions strictes : élément ET tag. Le slot Leader ne contourne PAS ces conditions.
                if let zk = source.character.zenkaiAbility {
                    let elementOK = receiver.character.element == zk.targetElement
                    let tagOK = receiver.character.hasTag(zk.targetTag)
                    if elementOK && tagOK && !zk.buffs.isZero {
                        total += zk.buffs
                        zkCount += 1
                        sources.append(ReceivedBuff(id: "zk-\(receiver.index)-\(source.index)",
                                                    sourceId: source.character.id,
                                                    sourceName: source.character.name,
                                                    kind: .zenkai,
                                                    buffs: zk.buffs,
                                                    reason: "\(zk.targetElement.shortName) + \(zk.targetTag)"))
                    }
                }
            }

            // --- Power Resonance (Ultra Ability) ---
            var resonance: UltraResonance? = nil
            if let tag = receiver.character.ultraAbilityTag, !tag.isEmpty {
                let matching = filled.filter { $0.character.hasTag(tag) }.count
                resonance = UltraResonance(tag: tag, isLeader: receiverIsLeader, matchingMembers: matching)
            }

            breakdowns.append(CharacterBreakdown(slotIndex: receiver.index,
                                                 character: receiver.character,
                                                 isLeader: receiverIsLeader,
                                                 total: total,
                                                 zAbilityCount: zCount,
                                                 zenkaiCount: zkCount,
                                                 sources: sources,
                                                 ultraResonance: resonance))
        }

        // --- Résumé d'équipe ---
        let members = filled.map { $0.character }
        let count = members.count

        let abilityBonus = breakdowns.reduce(0.0) { $0 + $1.total.mainTotal }
        let average = count > 0 ? abilityBonus / Double(count) : 0

        let present = Set(members.map { $0.element })
        let covered = ElementType.mainColors.filter { present.contains($0) }
        let missing = ElementType.mainColors.filter { !present.contains($0) }

        var tagCounts: [String: Int] = [:]
        for m in members {
            for t in Set(m.tags) { tagCounts[t, default: 0] += 1 }
        }
        let dominant = tagCounts
            .map { TagCount(tag: $0.key, count: $0.value) }
            .sorted { lhs, rhs in
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.tag.localizedCaseInsensitiveCompare(rhs.tag) == .orderedAscending
            }
        let shared = dominant.filter { $0.count >= 2 }
        let dominantTop = Array((shared.isEmpty ? dominant : shared).prefix(4))

        let hpBench = members.filter { $0.isHPBench }
        let hasHP = !hpBench.isEmpty

        // Score de synergie (0–100)
        // 1) Bonus reçus : moyenne par membre, 250 % = maximum (45 pts)
        let bonusScore = min(1.0, average / 250.0) * 45.0
        // 2) Couverture des 5 couleurs principales (20 pts)
        let colorScore = Double(covered.count) / 5.0 * 20.0
        // 3) Cohésion des tags : part de l'équipe partageant le tag dominant (15 pts)
        let topTagCount = dominant.first?.count ?? 0
        let tagScore = count > 0 ? Double(topTagCount) / Double(count) * 15.0 : 0
        // 4) Banc HP (10 pts)
        let hpScore = hasHP ? 10.0 : 0.0
        // 5) Équipe complète (5 pts) + Leader défini (5 pts)
        let fullScore = Double(count) / Double(SavedTeam.slotCount) * 5.0
        let leaderScore = leader != nil ? 5.0 : 0.0
        // 6) Présence d'unités sommet LEGEND (LR) / ULTRA, LR prioritaire en Leader / Core.
        let topTier = members.filter { $0.rarity.isTopTier }.count
        let legendCount = members.filter { $0.rarity == .legend }.count
        let rarityScore = min(5.0, Double(topTier) * 1.2 + Double(legendCount) * 0.8)

        let rawScore = bonusScore + colorScore + tagScore + hpScore + fullScore + leaderScore + rarityScore
        let score = max(0, min(100, Int(rawScore.rounded())))

        // --- Conseils ---
        var tips: [String] = []
        if leader != nil {
            tips.append("Le Leader partage sa Capacité Z à toute l'équipe, et reçoit celles de tous ses coéquipiers.")
            if leader?.rarity == .legend {
                tips.append("Leader LEGEND (LR) : unité sommet, prioritaire pour le slot 1 avec les ULTRA.")
            }
        } else {
            tips.append("Aucun Leader : place un personnage dans le slot 1 pour profiter de la règle du Leader.")
        }
        if count < SavedTeam.slotCount {
            tips.append("Équipe incomplète : \(count)/6 personnages. Remplis tous les slots, banc compris.")
        }
        if !hasHP {
            tips.append("Ajoute un banc HP (+Max Health), par ex. Gotenks YEL, Pan ou Mai.")
        }
        for e in missing {
            tips.append("Couleur manquante : \(e.displayName.uppercased())")
        }
        if let top = dominant.first, count >= 3, Double(top.count) / Double(count) < 0.5 {
            tips.append("Peu de tags communs : regroupe l'équipe autour d'un tag (ex. \(top.tag)) pour activer plus de Capacités Z.")
        }
        if count >= 2 {
            let weak = breakdowns.filter { $0.total.mainTotal < average * 0.5 }
            for w in weak.prefix(2) {
                tips.append("\(w.character.name) reçoit peu de bonus : vérifie ses tags ou envisage un remplaçant.")
            }
        }
        for m in members where m.zAbility.buffs.isZero && m.zAbility.targetTags.isEmpty {
            tips.append("\(m.name) : Capacité Z non chargée. Ouvre « Données dblegends.net » et complète les détails.")
        }
        for source in filled {
            guard let zk = source.character.zenkaiAbility else { continue }
            let beneficiaries = filled.filter {
                $0.character.id != source.character.id
                    && $0.character.element == zk.targetElement
                    && $0.character.hasTag(zk.targetTag)
            }
            if beneficiaries.isEmpty {
                tips.append("Le Zenkai de \(source.character.name) ne profite à personne (cible : \(zk.targetElement.shortName) + \(zk.targetTag)).")
            }
        }
        for b in breakdowns {
            if let res = b.ultraResonance, !res.isLeader && res.matchingMembers <= 1 {
                tips.append("\(b.character.name) : Power Resonance faible (seul porteur du tag \(res.tag)). Mets-le Leader ou ajoute des \(res.tag).")
            }
        }
        if tips.count == 1 && missing.isEmpty && hasHP && count == SavedTeam.slotCount {
            tips.append("Belle synergie : aucune faiblesse majeure détectée.")
        }

        // --- Notes de matchup ---
        var notes: [String] = []
        for e in covered {
            if let strong = e.strongAgainst, let weak = e.weakAgainst {
                notes.append("\(e.shortName) : fort contre \(strong.shortName), faible contre \(weak.shortName)")
            }
        }
        if present.contains(.light) { notes.append("LGT : avantage contre DRK") }
        if present.contains(.dark) { notes.append("DRK : avantage contre LGT") }

        return TeamAnalysis(memberCount: count,
                            synergyScore: score,
                            abilityBonus: abilityBonus,
                            averageBonusPerMember: average,
                            coveredElements: covered,
                            missingElements: missing,
                            dominantTags: dominantTop,
                            hasHPBench: hasHP,
                            hpBenchNames: hpBench.map { $0.name },
                            recommendations: tips,
                            breakdowns: breakdowns,
                            matchupNotes: notes)
    }

    /// Résumé texte compact (utilisé par les Raccourcis / App Intents).
    static func textSummary(team: SavedTeam?, characters: [DBLCharacter]) -> String {
        guard let team = team else { return "Aucune équipe enregistrée dans DBL Team Builder." }
        let slots: [DBLCharacter?] = team.slots.map { id in
            guard let id = id else { return nil }
            return characters.first { $0.id == id }
        }
        let analysis = analyze(slots: slots)
        guard analysis.memberCount > 0 else { return "\(team.name) : équipe vide." }
        var lines: [String] = []
        lines.append("\(team.name) — Synergie \(analysis.synergyScore)/100 — Bonus ≈ \(Int(analysis.abilityBonus.rounded()))%")
        for b in analysis.breakdowns {
            let role = b.isLeader ? "Leader" : (b.slotIndex < 3 ? "Combat" : "Banc")
            lines.append("\(role) : \(b.character.name) [\(b.character.element.shortName)] \(formatPercent(b.total.mainTotal))")
        }
        if !analysis.missingElements.isEmpty {
            lines.append("Couleurs manquantes : " + analysis.missingElements.map { $0.shortName }.joined(separator: ", "))
        }
        return lines.joined(separator: "\n")
    }
}
