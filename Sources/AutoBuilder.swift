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
        case .bestTeam: return "Optimisation déterministe : chaque équipe candidate est notée par le moteur de synergie."
        case .aroundCharacter: return "Tu choisis 1 perso ; l'app complète les 5 coéquipiers selon les règles DBL."
        case .byTag: return "Construit la meilleure équipe de 6 autour d'un tag, sans tirage aléatoire."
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

struct AutoBuildProof {
    var abilityBonus: Double
    var synergyScore: Int
    var coreTag: String
    var leaderReason: String
    var slotReasons: [String]
    var zenkaiLines: [String]
    var hpBenchLine: String
    var coreColorLine: String
}

struct AutoBuildResult {
    var memberIds: [String]
    var slotEquips: [[String]]
    var notes: [String]
    var usedBox: Bool
    var fallbackNote: String?
    var analysis: TeamAnalysis
    var equipNotes: [String]
    var proof: AutoBuildProof
}

// MARK: - Moteur déterministe

enum AutoBuilder {

    @MainActor
    static func ownedCharacters(from store: CharacterStore) -> [DBLCharacter] {
        store.allCharacters.filter { store.isOwned($0.id) }
    }

    @MainActor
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

    @MainActor
    static func build(request: AutoBuildRequest,
                      store: CharacterStore,
                      cache: DBLegendsCache?) -> AutoBuildResult? {
        let resolved = resolvePool(store: store, preferBox: request.preferBox)
        return build(pool: resolved.pool, request: request, cache: cache, usedBox: resolved.usedBox, fallbackNote: resolved.note)
    }

    /// Construction déterministe à partir d'un pool explicite (utilisée aussi par l'audit CI).
    static func build(pool rawPool: [DBLCharacter],
                      request: AutoBuildRequest,
                      cache: DBLegendsCache?,
                      usedBox: Bool = false,
                      fallbackNote: String? = nil) -> AutoBuildResult? {
        let pool = unique(rawPool).sorted { $0.id < $1.id }
        guard pool.count >= SavedTeam.slotCount else { return nil }

        let locked: DBLCharacter?
        let forcedTag: String?
        switch request.mode {
        case .bestTeam:
            locked = nil
            forcedTag = nil
        case .aroundCharacter:
            guard let anchorID = request.anchorID,
                  let anchor = pool.first(where: { $0.id == anchorID }) else { return nil }
            locked = anchor
            forcedTag = nil
        case .byTag:
            let tag = (request.tag ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !tag.isEmpty else { return nil }
            locked = nil
            forcedTag = tag
        }

        var working = pool
        if let locked = locked, !working.contains(where: { $0.id == locked.id }) {
            working.append(locked)
        }

        guard var best = optimize(pool: working, locked: locked, forcedTag: forcedTag) else { return nil }
        best = placeLeader(best, locked: locked)
        best = repairBench(best, pool: working, locked: locked)
        let analysis = SynergyEngine.analyze(slots: best.slots.map { $0 })

        var slotEquips = SavedTeam.normalizedEquips([])
        var equipNotes: [String] = []
        if request.includeEquipment {
            for slot in 0..<SavedTeam.slotCount {
                if request.coreOnlyEquipment && slot >= 3 { continue }
                let picks = EquipmentCatalog.pickThree(for: best.slots[slot], slot: slot, cache: cache)
                var ids = picks.map(\.id)
                while ids.count < SavedTeam.equipSlotCount { ids.append("") }
                slotEquips[slot] = ids
                if picks.isEmpty {
                    equipNotes.append("Slot \(slot + 1) · \(best.slots[slot].name) : aucun équipement compatible.")
                } else {
                    let names = picks.map { "\($0.name) (\($0.rank.label), \($0.focus.label))" }.joined(separator: " · ")
                    equipNotes.append("Slot \(slot + 1) · \(best.slots[slot].name) : \(names)")
                }
            }
        }

        let proof = makeProof(slots: best.slots, analysis: analysis, coreTag: best.coreTag)
        var notes = [usedBox ? "Source : Ma Box." : "Source : toute la base."]
        if let fallback = fallbackNote { notes.insert(fallback, at: 0) }
        notes.append("Bonus de Capacité exact : \(formatExact(analysis.abilityBonus)) · Synergie \(analysis.synergyScore)/100.")
        notes.append(proof.leaderReason)
        notes.append(contentsOf: proof.slotReasons)
        notes.append(proof.coreColorLine)
        notes.append(proof.hpBenchLine)
        notes.append(contentsOf: proof.zenkaiLines)

        return AutoBuildResult(memberIds: best.slots.map(\.id),
                               slotEquips: slotEquips,
                               notes: notes,
                               usedBox: usedBox,
                               fallbackNote: fallbackNote,
                               analysis: analysis,
                               equipNotes: equipNotes,
                               proof: proof)
    }

    @MainActor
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
                notes.append("\(character.name) : aucun équipement compatible.")
            } else {
                notes.append("\(character.name) : " + picks.map(\.name).joined(separator: " · "))
            }
        }
        return (slotEquips, notes)
    }

    // MARK: Optimisation

    private struct Candidate {
        var slots: [DBLCharacter]
        var coreTag: String
        var score: Double
    }

    private static func optimize(pool: [DBLCharacter], locked: DBLCharacter?, forcedTag: String?) -> Candidate? {
        let tags: [String]
        if let forcedTag = forcedTag {
            tags = [forcedTag]
        } else if let locked = locked {
            tags = locked.tags.isEmpty ? candidateTags(in: pool) : locked.tags
        } else {
            tags = candidateTags(in: pool)
        }

        var best: Candidate?
        for tag in tags {
            if let candidate = bestTeam(forTag: tag, pool: pool, locked: locked) {
                if best == nil || candidate.score > best!.score
                    || (candidate.score == best!.score && candidate.slots.map(\.id).joined() < best!.slots.map(\.id).joined()) {
                    best = candidate
                }
            }
        }
        if best == nil {
            best = fallbackTeam(pool: pool, locked: locked, forcedTag: forcedTag)
        }
        return best
    }

    private static func bestTeam(forTag tag: String, pool: [DBLCharacter], locked: DBLCharacter?) -> Candidate? {
        let tagged = pool.filter { $0.hasTag(tag) }.sorted { corePower($0) > corePower($1) || ($0.id < $1.id && corePower($0) == corePower($1)) }
        guard tagged.count >= 2 || (locked?.hasTag(tag) ?? false) else { return nil }

        let leaders = leaderCandidates(pool: pool, coreTag: tag, locked: locked)
        let corePool = Array(tagged.prefix(14))
        var best: Candidate?

        for leader in leaders {
            if let locked = locked, locked.id != leader.id && !corePool.contains(where: { $0.id == locked.id }) && !locked.hasTag(tag) {
                // L'ancre hors tag ne peut être que Leader.
                continue
            }
            let availableCore = corePool.filter { $0.id != leader.id }
            let pairs = combinations(availableCore, k: 2)
            for pair in pairs {
                let core = pair
                if core.contains(where: { !$0.hasTag(tag) }) { continue }
                if let locked = locked, locked.id != leader.id,
                   !core.contains(where: { $0.id == locked.id }),
                   !locked.hasTag(tag) {
                    // Ancre hors tag : uniquement Leader, déjà traité quand leader == locked.
                    continue
                }

                let used = Set([leader.id] + core.map(\.id))
                guard let bench = pickBench(pool: pool, used: used, core: core, coreTag: tag, locked: locked, leader: leader) else { continue }
                if let locked = locked {
                    let ids = Set([leader.id] + core.map(\.id) + bench.map(\.id))
                    if !ids.contains(locked.id) { continue }
                }
                // Le placement Leader est réévalué ensuite sur les 3 permutations du Core.

                let slots = [leader] + core + bench
                let fighters = [leader] + core
                if bench.contains(where: { !buffsCore($0, coreFighters: fighters) }) {
                    let usedIDs = Set(slots.map(\.id))
                    let replacementExists = pool.contains { !usedIDs.contains($0.id) && buffsCore($0, coreFighters: fighters) }
                    if replacementExists { continue }
                }
                let score = scoreTeam(slots: slots, coreTag: tag)
                let candidate = Candidate(slots: slots, coreTag: tag, score: score)
                if best == nil || candidate.score > best!.score
                    || (candidate.score == best!.score && slots.map(\.id).joined() < best!.slots.map(\.id).joined()) {
                    best = candidate
                }
            }
        }
        return best
    }

    private static func leaderCandidates(pool: [DBLCharacter], coreTag: String, locked: DBLCharacter?) -> [DBLCharacter] {
        if let locked = locked {
            // L'ancre peut être Leader, surtout ULTRA / LR hors tag.
            var list = [locked]
            let others = pool.filter { $0.id != locked.id }
                .sorted { leaderFitness($0, coreTag: coreTag) > leaderFitness($1, coreTag: coreTag) || ($0.id < $1.id && leaderFitness($0, coreTag: coreTag) == leaderFitness($1, coreTag: coreTag)) }
            list.append(contentsOf: others.prefix(8))
            return unique(list)
        }
        return Array(pool.sorted {
            let lf = leaderFitness($0, coreTag: coreTag)
            let rf = leaderFitness($1, coreTag: coreTag)
            return lf > rf || ($0.id < $1.id && lf == rf)
        }.prefix(10))
    }

    private static func pickBench(pool: [DBLCharacter],
                                  used: Set<String>,
                                  core: [DBLCharacter],
                                  coreTag: String,
                                  locked: DBLCharacter?,
                                  leader: DBLCharacter) -> [DBLCharacter]? {
        var remaining = pool.filter { !used.contains($0.id) }
        var bench: [DBLCharacter] = []

        if let locked = locked, locked.id != leader.id, !core.contains(where: { $0.id == locked.id }) {
            bench.append(locked)
            remaining.removeAll { $0.id == locked.id }
        }

        if bench.count < 3 && !bench.contains(where: { isHPBenchForCore($0, core: core, coreTag: coreTag) }) {
            let hp = remaining
                .filter { isHPBenchForCore($0, core: core, coreTag: coreTag) }
                .sorted { hpBenchValue($0, core: core) > hpBenchValue($1, core: core) || ($0.id < $1.id && hpBenchValue($0, core: core) == hpBenchValue($1, core: core)) }
                .first
            if let hp = hp {
                bench.append(hp)
                remaining.removeAll { $0.id == hp.id }
            }
        }

        let ranked = remaining
            .filter { buffsCore($0, coreFighters: [leader] + core) }
            .sorted { benchValue($0, core: core) > benchValue($1, core: core) || ($0.id < $1.id && benchValue($0, core: core) == benchValue($1, core: core)) }

        for unit in ranked where bench.count < 3 {
            bench.append(unit)
        }
        if bench.count < 3 {
            // Dernier recours déterministe : complète le banc, le score pénalisera tout banc mort.
            let fillers = remaining
                .filter { unit in !bench.contains(where: { $0.id == unit.id }) }
                .sorted { benchValue($0, core: core) > benchValue($1, core: core) || ($0.id < $1.id && benchValue($0, core: core) == benchValue($1, core: core)) }
            for unit in fillers where bench.count < 3 {
                bench.append(unit)
            }
        }
        return bench.count == 3 ? bench : nil
    }

    // MARK: Règles DBL

    /// Un banc buff le Core (slots 2–3) si sa Capacité Z touche un tag du Core,
    /// ou si son Zenkai matche EXACTEMENT élément + tag d'un combattant Core.
    /// Le slot Leader ne contourne jamais le Zenkai.
    static func buffsCore(_ unit: DBLCharacter, core: [DBLCharacter]) -> Bool {
        buffsCore(unit, coreFighters: core)
    }

    /// `coreFighters` = slots 1–3. La Capacité Z doit toucher les slots 2–3 ;
    /// le Zenkai doit matcher élément + tag (ou rareté) d'un combattant des slots 1–3.
    /// Le slot Leader ne contourne jamais le Zenkai.
    static func buffsCore(_ unit: DBLCharacter, coreFighters: [DBLCharacter]) -> Bool {
        let tagTargets = coreFighters.count == 3 ? Array(coreFighters.dropFirst()) : coreFighters
        for fighter in tagTargets where fighter.id != unit.id {
            if unit.zAbility.applies(to: fighter) && !unit.zAbility.buffs.isZero {
                return true
            }
        }
        if let zk = unit.zenkaiAbility, !zk.buffs.isZero {
            return coreFighters.contains { $0.id != unit.id && zk.applies(to: $0) }
        }
        return false
    }

    static func isHPBenchForCore(_ unit: DBLCharacter, core: [DBLCharacter], coreTag: String) -> Bool {
        let hp = unit.zAbility.buffs.maxHealth + (unit.zenkaiAbility?.buffs.maxHealth ?? 0)
        guard hp > 0 else { return false }
        if unit.zAbility.buffs.maxHealth > 0 {
            if SynergyEngine.tagsIntersect([coreTag], unit.zAbility.targetTags) { return true }
            if core.contains(where: { unit.zAbility.applies(to: $0) }) { return true }
        }
        if let zk = unit.zenkaiAbility, zk.buffs.maxHealth > 0 {
            return core.contains { zk.applies(to: $0) }
        }
        return false
    }

    /// Évalue les 3 placements possibles du Leader parmi les slots 1–3.
    /// Un ULTRA hors Leader perd sa Power Resonance dès qu'un coéquipier n'a pas son tag :
    /// s'il gagne à être Leader, il y est placé.
    private static func placeLeader(_ candidate: Candidate, locked: DBLCharacter?) -> Candidate {
        let trio = Array(candidate.slots.prefix(3))
        let bench = Array(candidate.slots.suffix(3))
        var bestSlots = candidate.slots
        var bestScore = scoreTeam(slots: candidate.slots, coreTag: candidate.coreTag)
        for index in 0..<3 {
            var next = trio
            next.swapAt(0, index)
            let slots = next + bench
            let score = scoreTeam(slots: slots, coreTag: candidate.coreTag)
            if score > bestScore || (score == bestScore && slots.map(\.id).joined() < bestSlots.map(\.id).joined()) {
                bestScore = score
                bestSlots = slots
            }
        }
        // Un ULTRA resté sur le banc peut aussi monter Leader si cela augmente le score.
        for (benchIndex, unit) in bench.enumerated() where unit.rarity == .ultra {
            var nextBench = bench
            let displaced = bestSlots[0]
            nextBench[benchIndex] = displaced
            let slots = [unit] + Array(bestSlots[1...2]) + nextBench
            if let locked = locked, !slots.contains(where: { $0.id == locked.id }) { continue }
            let core = Array(slots[1...2])
            if !buffsCore(displaced, coreFighters: [slots[0]] + core) { continue }
            let score = scoreTeam(slots: slots, coreTag: candidate.coreTag)
            if score > bestScore {
                bestScore = score
                bestSlots = slots
            }
        }
        return Candidate(slots: bestSlots, coreTag: candidate.coreTag, score: bestScore)
    }

    /// Conservé pour les tests : un ULTRA hors Leader n'est acceptable que si les 5 coéquipiers partagent son tag.
    static func ultraPlacementIsSafe(slots: [DBLCharacter]) -> Bool {
        for (index, fighter) in slots.enumerated() where index > 0 && fighter.rarity == .ultra {
            guard let tag = fighter.ultraAbilityTag, !tag.isEmpty else { continue }
            let teammates = slots.enumerated().filter { $0.offset != index }.map(\.element)
            if !teammates.allSatisfy({ $0.hasTag(tag) }) { return false }
        }
        return true
    }

    /// Remplace un banc mort quand le pool contient encore un buffer valide.
    /// Une ancre qui ne buff pas le Core est remontée en Leader.
    private static func repairBench(_ candidate: Candidate, pool: [DBLCharacter], locked: DBLCharacter?) -> Candidate {
        var slots = candidate.slots
        if let locked = locked,
           let index = slots.firstIndex(where: { $0.id == locked.id }),
           index >= 3,
           !buffsCore(locked, coreFighters: Array(slots.prefix(3))) {
            slots.swapAt(0, index)
        }
        var fighters = Array(slots.prefix(3))
        var used = Set(slots.map(\.id))
        for index in 3..<slots.count {
            if buffsCore(slots[index], coreFighters: fighters) { continue }
            if locked?.id == slots[index].id { continue }
            let replacement = pool
                .filter { !used.contains($0.id) && buffsCore($0, coreFighters: fighters) }
                .sorted {
                    let lv = benchValue($0, core: Array(fighters.dropFirst()))
                    let rv = benchValue($1, core: Array(fighters.dropFirst()))
                    return lv > rv || ($0.id < $1.id && lv == rv)
                }
                .first
            guard let replacement = replacement else { continue }
            used.remove(slots[index].id)
            used.insert(replacement.id)
            slots[index] = replacement
        }
        fighters = Array(slots.prefix(3))
        return Candidate(slots: slots, coreTag: candidate.coreTag, score: scoreTeam(slots: slots, coreTag: candidate.coreTag))
    }

    /// Repli déterministe si aucun tag ne produit une équipe complète.
    private static func fallbackTeam(pool: [DBLCharacter], locked: DBLCharacter?, forcedTag: String?) -> Candidate? {
        var ordered = pool.sorted { corePower($0) > corePower($1) || ($0.id < $1.id && corePower($0) == corePower($1)) }
        if let locked = locked {
            ordered.removeAll { $0.id == locked.id }
            ordered.insert(locked, at: 0)
        }
        guard ordered.count >= SavedTeam.slotCount else { return nil }
        let six = Array(ordered.prefix(SavedTeam.slotCount))
        let tag = forcedTag ?? locked?.tags.first ?? six[1].tags.first ?? "Core"
        let leader = locked ?? six.max { leaderFitness($0, coreTag: tag) < leaderFitness($1, coreTag: tag) } ?? six[0]
        let rest = pool.filter { $0.id != leader.id }
            .sorted { corePower($0) > corePower($1) || ($0.id < $1.id && corePower($0) == corePower($1)) }
        let core = Array(rest.prefix(2))
        guard core.count == 2,
              let bench = pickBench(pool: pool, used: Set([leader.id] + core.map(\.id)), core: core, coreTag: tag, locked: locked?.id == leader.id ? nil : locked, leader: leader) else { return nil }
        let slots = [leader] + core + bench
        return Candidate(slots: slots, coreTag: tag, score: scoreTeam(slots: slots, coreTag: tag))
    }

    // MARK: Score via SynergyEngine

    static func scoreTeam(slots: [DBLCharacter], coreTag: String) -> Double {
        let analysis = SynergyEngine.analyze(slots: slots.map { $0 })
        let leader = slots[0]
        let core = Array(slots[1...2])
        let bench = Array(slots[3...5])

        var score = analysis.abilityBonus * 1.0
        score += Double(analysis.synergyScore) * 3.0

        let coreColors = Set(([leader] + core).map(\.element))
        score += Double(coreColors.count) * 18
        if leader.element == core[0].element { score -= 22 }
        if leader.element == core[1].element { score -= 22 }
        if core[0].element == core[1].element { score -= 28 }

        if core.allSatisfy({ $0.hasTag(coreTag) }) { score += 24 }
        if leader.rarity == .ultra { score += 20 }
        if leader.rarity == .legend && !leader.hasTag(coreTag) { score += 18 }
        if leader.rarity == .legend { score += 10 }

        for (index, fighter) in slots.enumerated() where fighter.rarity == .ultra {
            guard let tag = fighter.ultraAbilityTag, !tag.isEmpty else { continue }
            let teammates = slots.enumerated().filter { $0.offset != index }.map(\.element)
            let sharedByAll = teammates.allSatisfy { $0.hasTag(tag) }
            if index == 0 {
                score += 48
            } else if sharedByAll {
                score += 16
            } else {
                // Hors Leader, la Power Resonance chute dès qu'un coéquipier n'a pas le tag.
                score -= 90
            }
        }

        var dead = 0
        for unit in bench {
            if buffsCore(unit, coreFighters: [leader] + core) {
                score += 16
            } else {
                dead += 1
                score -= 80
            }
        }
        if dead == 0 { score += 20 }

        if bench.contains(where: { isHPBenchForCore($0, core: core, coreTag: coreTag) }) {
            score += 26
        } else {
            score -= 18
        }

        // Zenkai : élément ET tag exacts sur les 3 combattants Core (slots 1–3).
        // Le slot Leader ne contourne jamais ces conditions.
        let coreFighters = [leader] + core
        var zenkaiOnCore = 0
        for unit in slots {
            guard let zk = unit.zenkaiAbility else { continue }
            let hits = coreFighters.filter { $0.id != unit.id && zk.applies(to: $0) }.count
            zenkaiOnCore += hits
        }
        score += Double(zenkaiOnCore) * 14

        score += rarityPower(leader) * 0.15
        score += core.reduce(0.0) { $0 + rarityPower($1) } * 0.12
        return score
    }

    // MARK: Helpers

    private static func unique(_ chars: [DBLCharacter]) -> [DBLCharacter] {
        var seen = Set<String>()
        var result: [DBLCharacter] = []
        for c in chars where !seen.contains(c.id) {
            seen.insert(c.id)
            result.append(c)
        }
        return result
    }

    private static func candidateTags(in pool: [DBLCharacter]) -> [String] {
        var counts: [String: Int] = [:]
        for c in pool {
            for t in Set(c.tags) { counts[t, default: 0] += 1 }
        }
        return counts
            .filter { $0.value >= 3 }
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(16)
            .map(\.key)
    }

    private static func combinations(_ items: [DBLCharacter], k: Int) -> [[DBLCharacter]] {
        guard k == 2 else { return [] }
        var result: [[DBLCharacter]] = []
        guard items.count >= 2 else { return result }
        for i in 0..<(items.count - 1) {
            for j in (i + 1)..<items.count {
                result.append([items[i], items[j]])
            }
        }
        return result
    }

    private static func rarityPower(_ c: DBLCharacter) -> Double {
        switch c.rarity {
        case .legend: return 46
        case .ultra: return 40
        case .legendsLimited: return 28
        case .sparking: return 16
        case .extreme: return 8
        case .hero: return 6
        }
    }

    private static func corePower(_ c: DBLCharacter) -> Double {
        rarityPower(c) + c.zAbility.buffs.mainTotal * 0.4 + (c.style == .melee || c.style == .ranged ? 8 : 0)
    }

    private static func leaderFitness(_ c: DBLCharacter, coreTag: String) -> Double {
        var score = rarityPower(c) + c.zAbility.buffs.mainTotal * 0.5
        if c.rarity == .ultra { score += 30 }
        if c.rarity == .legend { score += 26 }
        if !c.hasTag(coreTag) { score += 16 }
        if let tag = c.ultraAbilityTag, SynergyEngine.sameTag(tag, coreTag) { score += 10 }
        return score
    }

    private static func hpBenchValue(_ c: DBLCharacter, core: [DBLCharacter]) -> Double {
        let hp = c.zAbility.buffs.maxHealth + (c.zenkaiAbility?.buffs.maxHealth ?? 0)
        return hp + benchValue(c, core: core) * 0.2
    }

    private static func benchValue(_ c: DBLCharacter, core: [DBLCharacter]) -> Double {
        var score = c.zAbility.buffs.mainTotal
        if let zk = c.zenkaiAbility {
            let hits = core.filter { zk.applies(to: $0) }.count
            score += Double(hits) * 40 + zk.buffs.mainTotal
        }
        if c.zAbility.buffs.maxHealth > 0 { score += 12 }
        return score
    }

    private static func formatExact(_ value: Double) -> String {
        if value.rounded() == value { return "\(Int(value))%" }
        return String(format: "%.1f%%", value)
    }

    // MARK: Preuve de synergie

    private static func makeProof(slots: [DBLCharacter], analysis: TeamAnalysis, coreTag: String) -> AutoBuildProof {
        let leader = slots[0]
        let core = Array(slots[1...2])
        let bench = Array(slots[3...5])

        var leaderReason = "Slot 1 · Leader : \(leader.name) [\(leader.element.shortName) · \(leader.rarity.shortName)]"
        if leader.rarity == .ultra {
            leaderReason += " — ULTRA en Leader : Power Resonance complète sans exiger le tag, et règle du Leader sur les Capacités Z."
        } else if (leader.rarity == .legend || leader.rarity.isTopTier) && !leader.hasTag(coreTag) {
            leaderReason += " — carry hors tag \(coreTag) : il reçoit et partage toutes les Capacités Z grâce au slot Leader."
        } else if !leader.hasTag(coreTag) {
            leaderReason += " — hors tag \(coreTag) : le slot Leader ignore les conditions de tag des Capacités Z."
        } else {
            leaderReason += " — meilleur support Z du noyau \(coreTag)."
        }

        var slotReasons: [String] = []
        slotReasons.append("Slot 2 · Core : \(core[0].name) [\(core[0].element.shortName)] — tag \(coreTag), combattant principal.")
        slotReasons.append("Slot 3 · Core : \(core[1].name) [\(core[1].element.shortName)] — tag \(coreTag), combattant principal.")
        for (offset, unit) in bench.enumerated() {
            let slot = offset + 4
            var why = "Slot \(slot) · Banc : \(unit.name)"
            if isHPBenchForCore(unit, core: core, coreTag: coreTag) {
                why += " — banc HP : +\(Int(unit.zAbility.buffs.maxHealth))% Max Health pour le Core \(coreTag)."
            } else if let zk = unit.zenkaiAbility,
                      let target = ([leader] + core).first(where: { zk.applies(to: $0) }) {
                why += " — Zenkai actif sur \(target.name) (\(zk.targetElement.shortName) + \(zk.targetTag))."
            } else if buffsCore(unit, coreFighters: [leader] + core) {
                why += " — Capacité Z \(unit.zAbility.buffs.summary) vers le Core."
            } else {
                why += " — ATTENTION : ne buff pas le Core."
            }
            slotReasons.append(why)
        }

        var zenkaiLines: [String] = []
        let coreFighters = [leader] + core
        for fighter in coreFighters {
            let sources = slots.compactMap { unit -> String? in
                guard unit.id != fighter.id, let zk = unit.zenkaiAbility else { return nil }
                guard zk.applies(to: fighter) else { return nil }
                return unit.name
            }
            if sources.isEmpty {
                zenkaiLines.append("Zenkai reçus par \(fighter.name) : aucun (élément + tag exacts exigés, le Leader ne contourne pas).")
            } else {
                zenkaiLines.append("Zenkai reçus par \(fighter.name) : " + sources.joined(separator: ", ") + ".")
            }
        }

        let hp = bench.first { isHPBenchForCore($0, core: core, coreTag: coreTag) }
        let hpLine = hp.map { "Banc HP retenu : \($0.name) (+\(Int($0.zAbility.buffs.maxHealth))% Max Health, tag Core \(coreTag))." }
            ?? "Banc HP : aucun buffer PV compatible avec le tag Core \(coreTag) dans le pool."

        let colors = ([leader] + core).map { "\($0.name) \($0.element.shortName)" }.joined(separator: " · ")
        let distinct = Set(([leader] + core).map(\.element)).count
        let colorLine = "Couleurs Core (slots 1–3) : \(colors) — \(distinct) couleur(s) distincte(s)."

        return AutoBuildProof(abilityBonus: analysis.abilityBonus,
                              synergyScore: analysis.synergyScore,
                              coreTag: coreTag,
                              leaderReason: leaderReason,
                              slotReasons: slotReasons,
                              zenkaiLines: zenkaiLines,
                              hpBenchLine: hpLine,
                              coreColorLine: colorLine)
    }
}
