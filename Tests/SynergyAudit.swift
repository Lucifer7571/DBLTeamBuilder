import Foundation

@main
enum SynergyAudit {
    static func main() {
        var failures: [String] = []
        let pool = CharacterDatabase.builtIn
        if pool.count < 6 {
            fputs("Roster intégré trop petit\n", stderr)
            exit(1)
        }

        func check(_ result: AutoBuildResult?, label: String) {
            guard let result else {
                failures.append("\(label) : aucune équipe")
                return
            }
            let ids = result.memberIds
            if ids.count != 6 || Set(ids).count != 6 || ids.contains(where: { $0.isEmpty }) {
                failures.append("\(label) : il faut 6 personnages uniques")
                return
            }
            let slots = ids.compactMap { id in pool.first { $0.id == id } }
            guard slots.count == 6 else {
                failures.append("\(label) : personnage hors roster")
                return
            }

            let tag = result.proof.coreTag
            let current = AutoBuilder.scoreTeam(slots: slots, coreTag: tag)
            let trio = Array(slots.prefix(3))
            let bench = Array(slots.suffix(3))
            for index in 0..<3 {
                var next = trio
                next.swapAt(0, index)
                let permuted = next + bench
                let score = AutoBuilder.scoreTeam(slots: permuted, coreTag: tag)
                if score > current + 0.001 {
                    failures.append("\(label) : placer \(permuted[0].name) en Leader donne un meilleur score")
                }
            }

            if !AutoBuilder.ultraPlacementIsSafe(slots: slots) {
                // Acceptable seulement si aucune permutation du Core ne rend le placement sûr avec un meilleur score.
                var saferExists = false
                for index in 0..<3 {
                    var next = trio
                    next.swapAt(0, index)
                    let permuted = next + bench
                    if AutoBuilder.ultraPlacementIsSafe(slots: permuted)
                        && AutoBuilder.scoreTeam(slots: permuted, coreTag: tag) >= current - 0.001 {
                        saferExists = true
                    }
                }
                if saferExists {
                    failures.append("\(label) : ULTRA hors Leader alors qu'un placement Leader est au moins aussi bon")
                }
            }

            let analysis = SynergyEngine.analyze(slots: slots.map { $0 })
            for breakdown in analysis.breakdowns {
                for source in breakdown.sources where source.kind == .zenkai {
                    guard let unit = slots.first(where: { $0.id == source.sourceId }),
                          let zk = unit.zenkaiAbility else {
                        failures.append("\(label) : source Zenkai introuvable")
                        continue
                    }
                    if !zk.applies(to: breakdown.character) {
                        failures.append("\(label) : Zenkai \(unit.name) compté sans condition exacte sur \(breakdown.character.name)")
                    }
                }
            }

            let coreFighters = Array(slots.prefix(3))
            let benchUnits = Array(slots.suffix(3))
            let unusedBuffers = pool.filter { unit in
                !ids.contains(unit.id) && AutoBuilder.buffsCore(unit, coreFighters: coreFighters)
            }
            if !unusedBuffers.isEmpty {
                for unit in benchUnits where !AutoBuilder.buffsCore(unit, coreFighters: coreFighters) {
                    failures.append("\(label) : banc mort \(unit.name) alors qu'un buffer valide existe")
                }
            }

            for (slot, row) in result.slotEquips.enumerated() {
                let character = slots[slot]
                let filled = row.filter { !$0.isEmpty }
                if Set(filled).count != filled.count {
                    failures.append("\(label) : équipement en double sur \(character.name)")
                }
                for equipID in filled {
                    guard let equip = EquipmentCatalog.item(id: equipID, cache: nil) else {
                        failures.append("\(label) : équipement inconnu \(equipID)")
                        continue
                    }
                    if !EquipmentCatalog.canEquip(equip, character: character) {
                        failures.append("\(label) : \(equip.name) incompatible avec \(character.name) (\(equip.conditionSummary))")
                    }
                }
            }
        }

        let base = AutoBuildRequest(mode: .bestTeam, preferBox: false, includeEquipment: true, coreOnlyEquipment: false, anchorID: nil, tag: nil)
        check(AutoBuilder.build(pool: pool, request: base, cache: nil), label: "100% Auto")

        var tags = Set(DBLTags.all)
        for character in pool { tags.formUnion(character.tags) }
        for tag in tags.sorted() {
            let members = pool.filter { $0.hasTag(tag) }.count
            guard members >= 2 else { continue }
            var request = base
            request.mode = .byTag
            request.tag = tag
            check(AutoBuilder.build(pool: pool, request: request, cache: nil), label: "Tag \(tag)")
        }

        for character in pool {
            var request = base
            request.mode = .aroundCharacter
            request.anchorID = character.id
            let result = AutoBuilder.build(pool: pool, request: request, cache: nil)
            check(result, label: "Ancre \(character.name)")
            if let result, !result.memberIds.contains(character.id) {
                failures.append("Ancre \(character.name) absente de l'équipe")
            }
        }

        if failures.isEmpty {
            print("SynergyAudit OK — \(pool.count) unités, tags et ancres vérifiés.")
            return
        }
        for failure in failures.prefix(40) {
            fputs(failure + "\n", stderr)
        }
        fputs("\(failures.count) échec(s)\n", stderr)
        exit(1)
    }
}
