import Foundation

// MARK: - Modes

enum AutoBuildMode: String, CaseIterable, Identifiable {
    case bestTeam
    case aroundCharacter
    case byTag

    var id: String { rawValue }

    var title: String {
        switch self {
        case .bestTeam: return "100 % Auto (Meilleure équipe)"
        case .aroundCharacter: return "Autour d'un perso"
        case .byTag: return "Par Tag"
        }
    }

    var subtitle: String {
        switch self {
        case .bestTeam: return "Évalue les tags et construit l'équipe au plus haut score de synergie."
        case .aroundCharacter: return "Tu choisis 1 perso ; l'app complète les 5 coéquipiers."
        case .byTag: return "Construit la meilleure équipe de 6 autour d'un tag."
        }
    }
}

struct AutoBuildRequest {
    var mode: AutoBuildMode
    var preferBox: Bool
    var includeEquipment: Bool
    var coreOnlyEquipment: Bool
    var anchorID: String?
    var tag: String?
}

struct AutoBuildResult {
    var memberIds: [String]
    var slotEquips: [[String]]
    var notes: [String]
    var usedBox: Bool
    var fallbackNote: String?
    var analysis: TeamAnalysis
    var equipNotes: [String]
}

// MARK: - Moteur

enum AutoBuilder {

    static func ownedCharacters(from store: CharacterStore) -> [DBLCharacter] {
        store.allCharacters.filter { store.isOwned($0.id) }
    }

    static func resolvePool(store: CharacterStore, preferBox: Bool) -> (pool: [DBLCharacter], usedBox: Bool, note: String?) {
        let owned = ownedCharacters(from: store)
        if preferBox {
            if owned.count >= SavedTeam.slotCount {
                return (owned, true, nil)
            }
            return (store.allCharacters, false,
                    "Ma Box contient \(owned.count) unité(s) (< 6) : sélection élargie à toute la base.")
        }
        return (store.allCharacters, false, nil)
    }

    static func build(request: AutoBuildRequest,
                      store: CharacterStore,
                      cache: DBLegendsCache?) -> AutoBuildResult? {
        let resolved = resolvePool(store: store, preferBox: request.preferBox)
        let pool = unique(resolved.pool)
        guard pool.count >= SavedTeam.slotCount else { return nil }

        let chosen: [DBLCharacter]
        switch request.mode {
        case .bestTeam:
            chosen = bestTeam(from: pool)
        case .aroundCharacter:
            guard let anchorID = request.anchorID, let anchor = pool.first(where: { $0.id == anchorID })
                    ?? store.character(id: anchorID) else { return nil }
            var working = pool
            if !working.contains(where: { $0.id == anchor.id }) { working.append(anchor) }
            chosen = around(anchor: anchor, from: working)
        case .byTag:
            let tag = (request.tag ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !tag.isEmpty else { return nil }
            chosen = team(forTag: tag, from: pool)
        }

        guard chosen.count == SavedTeam.slotCount else { return nil }
        let slotted = assignSlots(chosen)
        let members: [DBLCharacter?] = slotted.map { $0 }
        let analysis = SynergyEngine.analyze(slots: members)

        var slotEquips = SavedTeam.normalizedEquips([])
        var equipNotes: [String] = []
        if request.includeEquipment {
            for slot in 0..<SavedTeam.slotCount {
                if request.coreOnlyEquipment && slot >= 3 { continue }
                let picks = EquipmentCatalog.pickThree(for: slotted[slot], slot: slot, cache: cache)
                slotEquips[slot] = picks.map(\.id) + Array(repeating: "", count: max(0, SavedTeam.equipSlotCount - picks.count))
                if picks.isEmpty {
                    equipNotes.append("Slot \(slot + 1) · \(slotted[slot].name) : aucun équipement compatible.")
                } else {
                    let names = picks.map { "\($0.name) (\($0.rank.label), \($0.focus.label))" }.joined(separator: " · ")
                    equipNotes.append("Slot \(slot + 1) · \(slotted[slot].name) : \(names)")
                }
            }
        }

        var notes = breakdown(slots: slotted, analysis: analysis, usedBox: resolved.usedBox)
        if let fallback = resolved.note { notes.insert(fallback, at: 0) }

        return AutoBuildResult(memberIds: slotted.map(\.id),
                               slotEquips: slotEquips,
                               notes: notes,
                               usedBox: resolved.usedBox,
                               fallbackNote: resolved.note,
                               analysis: analysis,
                               equipNotes: equipNotes)
    }

    static func equipCurrentTeam(store: CharacterStore,
                                 cache: DBLegendsCache?,
                                 coreOnly: Bool) -> (equips: [[String]], notes: [String])? {
        guard let team = store.activeTeam else { return nil }
        let members = store.members(of: team)
        var slotEquips = SavedTeam.normalizedEquips(team.slotEquips)
        var notes: [String] = []
        for slot in 0..<SavedTeam.slotCount {
            guard let character = members[slot] else {
                slotEquips[slot] = Array(repeating: "", count: SavedTeam.equipSlotCount)
                continue
            }
            if coreOnly && slot >= 3 { continue }
            let picks = EquipmentCatalog.pickThree(for: character, slot: slot, cache: cache)
            var ids = picks.map(\.id)
            while ids.count < SavedTeam.equipSlotCount { ids.append("") }
            slotEquips[slot] = ids
            if picks.isEmpty {
                notes.append("\(character.name) : aucun équipement compatible dans le catalogue.")
            } else {
                notes.append("\(character.name) : " + picks.map(\.name).joined(separator: " · "))
            }
        }
        return (slotEquips, notes)
    }

    // MARK: Construction

    private static func unique(_ chars: [DBLCharacter]) -> [DBLCharacter] {
        var seen = Set<String>()
        var result: [DBLCharacter] = []
        for c in chars where !seen.contains(c.id) {
            seen.insert(c.id)
            result.append(c)
        }
        return result
    }

    private static func bestTeam(from pool: [DBLCharacter]) -> [DBLCharacter] {
        let tags = candidateTags(in: pool)
        var best: [DBLCharacter] = greedyFill(preferred: pool, pool: pool, locked: [])
        var bestScore = teamScore(best)
        for tag in tags {
            let team = team(forTag: tag, from: pool)
            let score = teamScore(team)
            if score > bestScore {
                best = team
                bestScore = score
            }
        }
        return best
    }

    private static func team(forTag tag: String, from pool: [DBLCharacter]) -> [DBLCharacter] {
        let tagged = pool.filter { $0.hasTag(tag) }
        return greedyFill(preferred: tagged.isEmpty ? pool : tagged, pool: pool, locked: [])
    }

    private static func around(anchor: DBLCharacter, from pool: [DBLCharacter]) -> [DBLCharacter] {
        let tag = dominantTag(of: [anchor]) ?? anchor.tags.first
        let preferred: [DBLCharacter]
        if let tag = tag {
            preferred = pool.filter { $0.id == anchor.id || $0.hasTag(tag) }
        } else {
            preferred = pool
        }
        return greedyFill(preferred: preferred, pool: pool, locked: [anchor])
    }

    private static func greedyFill(preferred: [DBLCharacter], pool: [DBLCharacter], locked: [DBLCharacter]) -> [DBLCharacter] {
        var picked = locked
        var used = Set(locked.map(\.id))
        let primary = preferred.sorted { unitScore($0, teammates: picked) > unitScore($1, teammates: picked) }
        for c in primary where picked.count < SavedTeam.slotCount {
            guard !used.contains(c.id) else { continue }
            picked.append(c)
            used.insert(c.id)
        }
        if picked.count < SavedTeam.slotCount {
            let fillers = pool.sorted { unitScore($0, teammates: picked) > unitScore($1, teammates: picked) }
            for c in fillers where picked.count < SavedTeam.slotCount {
                guard !used.contains(c.id) else { continue }
                picked.append(c)
                used.insert(c.id)
            }
        }
        return Array(picked.prefix(SavedTeam.slotCount))
    }

    private static func candidateTags(in pool: [DBLCharacter]) -> [String] {
        var counts: [String: Int] = [:]
        for c in pool {
            for t in Set(c.tags) { counts[t, default: 0] += 1 }
        }
        return counts
            .filter { $0.value >= 4 }
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(18)
            .map(\.key)
    }

    // MARK: Slots

    static func assignSlots(_ team: [DBLCharacter]) -> [DBLCharacter] {
        guard team.count == SavedTeam.slotCount else { return team }
        let leader = team.max { leaderScore($0, team: team) < leaderScore($1, team: team) } ?? team[0]
        var rest = team.filter { $0.id != leader.id }

        var core: [DBLCharacter] = []
        var usedColors = Set<ElementType>([leader.element])
        for _ in 0..<2 {
            let pick = rest.max { a, b in
                coreScore(a, usedColors: usedColors, leader: leader) < coreScore(b, usedColors: usedColors, leader: leader)
            }
            guard let pick = pick else { break }
            core.append(pick)
            usedColors.insert(pick.element)
            rest.removeAll { $0.id == pick.id }
        }

        let coreUnits = [leader] + core
        var bench: [DBLCharacter] = []
        if let hp = rest.max(by: { hpBenchScore($0, core: coreUnits) < hpBenchScore($1, core: coreUnits) }),
           hpBenchScore(hp, core: coreUnits) > 0 {
            bench.append(hp)
            rest.removeAll { $0.id == hp.id }
        }
        while bench.count < 3, !rest.isEmpty {
            let pick = rest.max { benchScore($0, core: coreUnits) < benchScore($1, core: coreUnits) }!
            bench.append(pick)
            rest.removeAll { $0.id == pick.id }
        }
        while core.count < 2, !bench.isEmpty {
            core.append(bench.removeFirst())
        }
        while bench.count < 3, !core.isEmpty {
            bench.append(core.removeLast())
        }
        return [leader] + core + bench
    }

    // MARK: Scores

    private static func rarityPower(_ c: DBLCharacter) -> Double {
        switch c.rarity {
        case .legend: return 46
        case .ultra: return 40
        case .legendsLimited: return 28
        case .sparking: return 16
        case .extreme: return 8
        }
    }

    private static func unitScore(_ c: DBLCharacter, teammates: [DBLCharacter]) -> Double {
        var score = rarityPower(c) + c.zAbility.buffs.mainTotal * 0.35
        if c.isZenkai { score += 10 }
        if c.isHPBench { score += 8 }
        if let tag = c.ultraAbilityTag, teammates.contains(where: { $0.hasTag(tag) }) || c.hasTag(tag) {
            score += 12
        }
        let colors = Set(teammates.map(\.element))
        if c.element.isMainColor && !colors.contains(c.element) { score += 7 }
        if let tag = dominantTag(of: teammates), c.hasTag(tag) { score += 9 }
        return score
    }

    private static func leaderScore(_ c: DBLCharacter, team: [DBLCharacter]) -> Double {
        var score = rarityPower(c) + c.zAbility.buffs.mainTotal * 0.5
        if c.rarity == .legend { score += 24 }
        if c.rarity == .ultra { score += 22 }
        if let tag = c.ultraAbilityTag {
            let matching = team.filter { $0.hasTag(tag) }.count
            score += Double(matching) * 6
        }
        if let dominant = dominantTag(of: team), !c.hasTag(dominant) {
            // Leader hors tag : sa Capacité Z part à toute l'équipe, et il reçoit celles de tous.
            score += 14
        }
        if c.style == .defense || c.style == .support { score += 3 }
        return score
    }

    private static func coreScore(_ c: DBLCharacter, usedColors: Set<ElementType>, leader: DBLCharacter) -> Double {
        var score = rarityPower(c) + c.zAbility.buffs.mainTotal * 0.25
        if c.element.isMainColor && !usedColors.contains(c.element) { score += 16 }
        if c.element == leader.element { score -= 6 }
        if c.style == .melee || c.style == .ranged { score += 8 }
        if c.isHPBench { score -= 4 }
        return score
    }

    private static func hpBenchScore(_ c: DBLCharacter, core: [DBLCharacter]) -> Double {
        guard c.isHPBench else { return 0 }
        var score = 20 + c.zAbility.buffs.maxHealth
        if let zk = c.zenkaiAbility { score += zk.buffs.maxHealth }
        let buffsCore = core.contains { receiver in
            SynergyEngine.tagsIntersect(receiver.tags, c.zAbility.targetTags)
                || receiver.element == c.zenkaiAbility?.targetElement
        }
        if buffsCore { score += 10 }
        return score
    }

    private static func benchScore(_ c: DBLCharacter, core: [DBLCharacter]) -> Double {
        var score = c.zAbility.buffs.mainTotal * 0.4 + rarityPower(c) * 0.3
        if let zk = c.zenkaiAbility {
            let hits = core.filter { $0.element == zk.targetElement && $0.hasTag(zk.targetTag) }.count
            score += Double(hits) * 18 + zk.buffs.mainTotal * 0.3
        }
        if c.isHPBench { score += 8 }
        return score
    }

    private static func teamScore(_ team: [DBLCharacter]) -> Double {
        guard team.count == SavedTeam.slotCount else { return -1 }
        let slotted = assignSlots(team)
        let analysis = SynergyEngine.analyze(slots: slotted.map { $0 })
        let zenkaiHits = analysis.breakdowns.reduce(0) { $0 + $1.zenkaiCount }
        let rarity = slotted.reduce(0.0) { $0 + rarityPower($1) }
        return Double(analysis.synergyScore) * 2.2
            + analysis.abilityBonus * 0.08
            + Double(analysis.coveredElements.count) * 9
            + (analysis.hasHPBench ? 14 : 0)
            + Double(zenkaiHits) * 5
            + rarity * 0.35
    }

    private static func dominantTag(of chars: [DBLCharacter]) -> String? {
        var counts: [String: Int] = [:]
        for c in chars { for t in Set(c.tags) { counts[t, default: 0] += 1 } }
        return counts.max { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value < rhs.value }
            return lhs.key > rhs.key
        }?.key
    }

    // MARK: Notes FR

    static func breakdown(slots: [DBLCharacter], analysis: TeamAnalysis, usedBox: Bool) -> [String] {
        var notes: [String] = []
        notes.append(usedBox ? "Source : Ma Box." : "Source : toute la base.")
        if let leader = slots.first {
            var why = "Leader (slot 1) : \(leader.name)"
            if leader.rarity == .legend {
                why += " — LEGEND (LR) placé Leader : unité sommet, règle du Leader et Capacités Z partagées."
            } else if leader.rarity == .ultra {
                why += " — ULTRA placé Leader pour la Power Resonance et la règle du Leader."
            } else if let tag = dominantTag(of: slots), !leader.hasTag(tag) {
                why += " — unité hors tag dominant (\(tag)) : elle partage et reçoit toutes les Capacités Z."
            } else {
                why += " — meilleur support de Capacités Z pour le slot Leader."
            }
            notes.append(why)
        }
        notes.append("Bonus de Capacité ≈ \(Int(analysis.abilityBonus.rounded()))% · Synergie \(analysis.synergyScore)/100.")
        if analysis.coveredElements.isEmpty {
            notes.append("Couverture des couleurs : aucune couleur principale.")
        } else {
            let covered = analysis.coveredElements.map(\.shortName).joined(separator: ", ")
            let missing = analysis.missingElements.map(\.shortName).joined(separator: ", ")
            notes.append(missing.isEmpty
                         ? "Couverture des couleurs : \(covered) (cycle complet)."
                         : "Couverture des couleurs : \(covered). Manquantes : \(missing).")
        }
        if analysis.hasHPBench {
            notes.append("Banc HP : " + analysis.hpBenchNames.joined(separator: ", ") + ".")
        } else {
            notes.append("Banc HP : aucun buffer PV trouvé dans le pool.")
        }
        var zenkaiLines: [String] = []
        for (index, c) in slots.enumerated() {
            guard let zk = c.zenkaiAbility else { continue }
            let hits = slots.enumerated().filter { pair in
                pair.offset != index
                    && pair.element.element == zk.targetElement
                    && pair.element.hasTag(zk.targetTag)
            }.map { $0.element.name }
            if hits.isEmpty {
                zenkaiLines.append("\(c.name) : Zenkai \(zk.targetElement.shortName) + \(zk.targetTag) sans cible dans l'équipe.")
            } else {
                zenkaiLines.append("\(c.name) : Zenkai actif sur \(hits.joined(separator: ", ")).")
            }
        }
        if zenkaiLines.isEmpty {
            notes.append("Zenkai actifs : aucun.")
        } else {
            notes.append(contentsOf: zenkaiLines)
        }
        if slots.count >= 6 {
            notes.append("Core (slots 2–3) : \(slots[1].name) [\(slots[1].element.shortName)] · \(slots[2].name) [\(slots[2].element.shortName)].")
            notes.append("Banc (slots 4–6) : \(slots[3].name), \(slots[4].name), \(slots[5].name).")
        }
        return notes
    }
}
