import Foundation
import Combine

enum DBLegendsImages {
    static let origin = "https://dblegends.net"

    static func absolute(_ path: String?) -> String? {
        guard let path = path, !path.isEmpty else { return nil }
        if path.hasPrefix("http") { return path }
        if path.hasPrefix("/") { return origin + path }
        return origin + "/" + path
    }
}

// MARK: - Modèles du cache dblegends.net
//
// Source vérifiée (pages HTML rendues côté serveur, pas d'API JSON publique) :
// - https://dblegends.net/characters : cartes <a href="character/ID" class="chara-list" data-charaname data-element data-rarity data-zenkai data-lf data-tags>
//   + dictionnaires JSON <script id="picks"> (noms des tags / épisodes).
// - https://dblegends.net/character/ID : blocs JSON <script id="data">, <script id="ab"> (textes des capacités), <script id="tr"> (noms des tags).
// - https://dblegends.net/equipment : bloc JSON <script id="eqdata"> (objets, conditions, personnages) + noms dans les liens /equip/ID.

struct NetCharacter: Codable, Hashable, Identifiable {
    var id: Int
    var name: String
    var code: String
    var element: ElementType
    var rarity: Rarity
    var isLegendsLimited: Bool
    var hasZenkai: Bool
    var style: BattleStyle
    /// Identifiants numériques des tags dblegends.net (tags, épisodes, élément, style, code...).
    var tagIDs: [Int]
    /// Ensembles de tags par forme (personnages à plusieurs formes), pour les conditions d'équipement.
    var tagSides: [[Int]]
    var tags: [String]
    var zAbility: ZAbility?
    var zenkaiAbility: ZenkaiAbility?
    var ultraAbilityTag: String?
    var detailsLoaded: Bool
    /// Portrait extrait de la carte (`/assets/card_icons/...`).
    var imageURL: String?

    var appID: String { "net-\(id)" }
    var pageURL: String { "https://dblegends.net/character/\(id)" }

    func asDBLCharacter() -> DBLCharacter {
        var display = name
        if rarity == .legend { display = "LR " + name }
        else if rarity == .ultra { display = "ULTRA " + name }
        else if isLegendsLimited { display = "LL " + name }
        display += " (\(element.shortName))"
        let z = zAbility ?? ZAbility(targetTags: [], buffs: .zero,
                                     description: detailsLoaded ? "Capacité Z non reconnue" : "Détails non chargés — complète depuis « Données dblegends.net »")
        return DBLCharacter(id: appID,
                            code: code,
                            name: display,
                            rarity: rarity == .legend ? .legend : (isLegendsLimited && rarity == .sparking ? .legendsLimited : rarity),
                            element: element,
                            style: style,
                            tags: tags,
                            zAbility: z,
                            zenkaiAbility: zenkaiAbility,
                            ultraAbilityTag: ultraAbilityTag,
                            recommendedEquips: [],
                            isCustom: false,
                            dblegendsId: id,
                            imageURL: imageURL)
    }
}

struct NetEquipment: Codable, Hashable, Identifiable {
    var id: Int
    var name: String
    var rarityName: String
    var awakened: Bool
    /// Groupes de conditions : OU entre groupes, ET à l'intérieur d'un groupe.
    var conditions: [[Int]]
    var conditionLabels: [[String]]
    var effects: [String]
    var imageURL: String?

    var conditionSummary: String {
        if conditionLabels.isEmpty || conditionLabels.allSatisfy({ $0.isEmpty }) { return "Tous les personnages" }
        return conditionLabels.map { $0.joined(separator: " + ") }.joined(separator: " ou ")
    }
}

struct DBLegendsCache: Codable {
    var syncedAt: Date
    var characters: [NetCharacter]
    var equipment: [NetEquipment]
    /// id de tag (en texte) -> nom
    var tagNames: [String: String]
}

enum DBLegendsNetError: LocalizedError {
    case badResponse(Int)
    case unreadable
    case nothingRecognized
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .badResponse(let code): return "dblegends.net a répondu avec le code \(code)."
        case .unreadable: return "Impossible de lire la réponse de dblegends.net."
        case .nothingRecognized: return "Aucune donnée reconnue dans ce contenu."
        case .invalidURL: return "Adresse invalide. Utilise une adresse du type https://dblegends.net/character/392."
        }
    }
}

// MARK: - Analyse HTML

enum DBLegendsHTML {

    static func decodeEntities(_ s: String) -> String {
        var out = s
        let named: [(String, String)] = [("&amp;", "&"), ("&quot;", "\""), ("&#039;", "'"), ("&#39;", "'"),
                                         ("&apos;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&nbsp;", " "), ("&middot;", "·")]
        for (k, v) in named { out = out.replacingOccurrences(of: k, with: v) }
        // Entités numériques décimales
        if out.contains("&#"), let re = try? NSRegularExpression(pattern: "&#(\\d+);") {
            let ns = out as NSString
            var result = ""
            var last = 0
            for m in re.matches(in: out, range: NSRange(location: 0, length: ns.length)) {
                result += ns.substring(with: NSRange(location: last, length: m.range.location - last))
                if let code = UInt32(ns.substring(with: m.range(at: 1))), let scalar = Unicode.Scalar(code) {
                    result += String(Character(scalar))
                }
                last = m.range.location + m.range.length
            }
            result += ns.substring(from: last)
            out = result
        }
        return out
    }

    static func matches(_ pattern: String, in text: String, options: NSRegularExpression.Options = [.dotMatchesLineSeparators]) -> [[String]] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: options) else { return [] }
        let ns = text as NSString
        return re.matches(in: text, range: NSRange(location: 0, length: ns.length)).map { m in
            (0..<m.numberOfRanges).map { i in
                let r = m.range(at: i)
                return r.location == NSNotFound ? "" : ns.substring(with: r)
            }
        }
    }

    static func attribute(_ name: String, in attrs: String) -> String? {
        let found = matches("\\b" + name + "=\"([^\"]*)\"", in: attrs)
        guard let first = found.first, first.count > 1 else { return nil }
        return decodeEntities(first[1])
    }

    /// Contenu d'un bloc <script id="..." type="application/json">.
    static func jsonBlock(_ id: String, in html: String) -> Data? {
        let pattern = "<script[^>]*id=\"" + id + "\"[^>]*>(.*?)</script>"
        guard let m = matches(pattern, in: html).first, m.count > 1 else { return nil }
        return m[1].data(using: .utf8)
    }

    static func element(from raw: String) -> ElementType? {
        switch raw.trimmingCharacters(in: .whitespaces).uppercased() {
        case "RED", "ROUGE": return .red
        case "YEL", "YELLOW", "JAUNE": return .yellow
        case "PUR", "PURPLE", "VIOLET": return .purple
        case "GRN", "GREEN", "VERT": return .green
        case "BLU", "BLUE", "BLEU": return .blue
        case "LGT", "LIGHT", "LUMIÈRE", "LUMIERE": return .light
        case "DRK", "DARK", "TÉNÈBRES", "TENEBRES": return .dark
        default: return nil
        }
    }

    static func element(fromName raw: String) -> ElementType? {
        switch raw.lowercased() {
        case "red": return .red
        case "yellow": return .yellow
        case "purple": return .purple
        case "green": return .green
        case "blue": return .blue
        case "light": return .light
        case "dark": return .dark
        default: return element(from: raw)
        }
    }

    static func style(fromTagIDs ids: [Int]) -> BattleStyle {
        if ids.contains(13002) { return .melee }
        if ids.contains(13003) { return .ranged }
        if ids.contains(13001) { return .defense }
        if ids.contains(13000) { return .support }
        return .melee
    }

    static func rarity(from raw: String, legendsLimited: Bool, code: String = "") -> Rarity {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        // dblegends.net encode la rareté LR dans data-rarity="LEGEND" (ex. DBL92-01L).
        // LEGENDS LIMITED reste un sous-type SPARKING signalé par data-lf="1".
        if token == "LEGEND" || token == "LR" || token == "LEGEND (LR)" { return .legend }
        if isLegendCardCode(code) { return .legend }
        switch token {
        case "ULTRA", "UL": return .ultra
        case "EXTREME", "EX": return .extreme
        case "HERO", "HE": return .hero
        default: return legendsLimited ? .legendsLimited : .sparking
        }
    }

    /// Cartes LEGEND : identifiant du type DBL92-01L (suffixe L, hors SPARKING …S / ULTRA …U).
    static func isLegendCardCode(_ code: String) -> Bool {
        let c = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard c.hasPrefix("DBL"), c.hasSuffix("L") else { return false }
        return c.range(of: #"^DBL\d{2}-\d{2}L$"#, options: .regularExpression) != nil
    }

    /// Tags techniques à masquer (genre, rareté, élément, style, code de carte).
    static func isDisplayTag(_ name: String, id: Int) -> Bool {
        if name.isEmpty { return false }
        if (12000..<12010).contains(id) || (13000..<13010).contains(id) || (15000..<15010).contains(id) { return false }
        if (60000..<61000).contains(id) { return false }
        if ["Male", "Female", "Homme", "Femme", "LEGEND", "ULTRA", "SPARKING", "EXTREME", "HERO"].contains(name) { return false }
        return true
    }

    static func aliases(for tag: String) -> [String] {
        if tag.lowercased().hasPrefix("sagas from the movies") { return ["Movies"] }
        return []
    }

    // MARK: Liste des personnages

    static func parseTagDictionary(charactersPage html: String) -> [String: String] {
        var names: [String: String] = [:]
        guard let data = jsonBlock("picks", in: html),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return names }
        for key in ["tg", "ep"] {
            guard let arr = obj[key] as? [Any] else { continue }
            for item in arr {
                guard let pair = item as? [Any], pair.count >= 2,
                      let id = (pair[0] as? NSNumber)?.intValue,
                      let name = pair[1] as? String else { continue }
                names[String(id)] = name
            }
        }
        return names
    }

    static func parseCharacterList(_ html: String, tagNames: [String: String]) -> [NetCharacter] {
        var result: [NetCharacter] = []
        var seen = Set<Int>()
        let cards = matches("<a href=\"/?character/(\\d+)\" class=\"chara-list[^\"]*\"([^>]*)>(.*?)</a>", in: html)
        for card in cards where card.count > 3 {
            guard let id = Int(card[1]), !seen.contains(id) else { continue }
            let attrs = card[2]
            guard let name = attribute("data-charaname", in: attrs) else { continue }
            let elementRaw = attribute("data-element", in: attrs) ?? ""
            guard let element = element(from: elementRaw) else { continue }
            let rarityRaw = attribute("data-rarity", in: attrs) ?? "SPARKING"
            let lf = attribute("data-lf", in: attrs) == "1"
            let zenkai = attribute("data-zenkai", in: attrs) == "1"
            let tagIDs = (attribute("data-tags", in: attrs) ?? "").split(separator: " ").compactMap { Int($0) }
            let code = matches("title=\"([^\"]*)\"", in: card[3]).first.flatMap { $0.count > 1 ? decodeEntities($0[1]) : nil } ?? ""
            let resolvedRarity = rarity(from: rarityRaw, legendsLimited: lf, code: code)
            let iconPath = matches("src=\"(/assets/card_icons/[^\"]+)\"", in: card[3]).first.flatMap { $0.count > 1 ? $0[1] : nil }
            let imageURL = DBLegendsImages.absolute(iconPath)
            var tags: [String] = []
            for t in tagIDs {
                guard let n = tagNames[String(t)], isDisplayTag(n, id: t) else { continue }
                if !tags.contains(n) { tags.append(n) }
                for a in aliases(for: n) where !tags.contains(a) { tags.append(a) }
            }
            seen.insert(id)
            result.append(NetCharacter(id: id, name: name, code: code, element: element,
                                       rarity: resolvedRarity,
                                       isLegendsLimited: lf, hasZenkai: zenkai,
                                       style: style(fromTagIDs: tagIDs),
                                       tagIDs: tagIDs, tagSides: [tagIDs], tags: tags,
                                       zAbility: nil, zenkaiAbility: nil, ultraAbilityTag: nil,
                                       detailsLoaded: false, imageURL: imageURL))
        }
        return result
    }

    // MARK: Équipements

    struct EquipmentParse {
        var equipment: [NetEquipment]
        /// id personnage -> ensembles de tags par forme
        var characterSides: [Int: [[Int]]]
        var conditionNames: [Int: String]
    }

    static func parseEquipmentPage(_ html: String) -> EquipmentParse? {
        guard let data = jsonBlock("eqdata", in: html),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = root["items"] as? [Any] else { return nil }

        var condNames: [Int: String] = [:]
        if let conds = root["conds"] as? [String: Any] {
            for (k, v) in conds {
                if let id = Int(k), let name = v as? String { condNames[id] = name }
            }
        }
        var rarNames: [String: String] = [:]
        if let rar = root["rar"] as? [String: Any] {
            for (k, v) in rar { if let s = v as? String { rarNames[k] = s } }
        }

        // Noms dans l'ordre des liens /equip/ID (même ordre que eqdata.items)
        let anchors = matches("<a href=\"/equip/(\\d+)\" class=\"eqc\"[^>]*title=\"([^\"]*)\"", in: html)
        var names: [Int: String] = [:]
        for a in anchors where a.count > 2 {
            if let id = Int(a[1]) { names[id] = decodeEntities(a[2]) }
        }

        let effectNames = (root["effects"] as? [Any])?.compactMap { ($0 as? [Any])?.first as? String } ?? []

        var equipment: [NetEquipment] = []
        for item in items {
            guard let arr = item as? [Any], arr.count >= 5, let id = (arr[0] as? NSNumber)?.intValue else { continue }
            let awakened = ((arr[2] as? NSNumber)?.intValue ?? 0) != 0
            var groups: [[Int]] = []
            if let cond = arr[4] as? [Any] {
                for g in cond {
                    if let ids = g as? [Any] {
                        groups.append(ids.compactMap { ($0 as? NSNumber)?.intValue })
                    }
                }
            }
            let labels = groups.map { group in group.map { condNames[$0] ?? "#\($0)" } }
            var effects: [String] = []
            if arr.count > 5, let eff = arr[5] as? [Any] {
                for e in eff {
                    if let i = (e as? NSNumber)?.intValue, i >= 0, i < effectNames.count { effects.append(effectNames[i]) }
                }
            }
            let rarKey = arr.count > 10 ? String((arr[10] as? NSNumber)?.intValue ?? 0) : ""
            let iconPath = matches("(?:src|href)=\"/?assets/equips/(EqIco(?:Ev)?_\(id)\\.webp)\"", in: html).first.flatMap { $0.count > 1 ? "/assets/equips/" + $0[1] : nil }
                ?? "/assets/equips/EqIco_\(id).webp"
            equipment.append(NetEquipment(id: id,
                                          name: names[id] ?? "Équipement #\(id)",
                                          rarityName: rarNames[rarKey] ?? "",
                                          awakened: awakened,
                                          conditions: groups,
                                          conditionLabels: labels,
                                          effects: effects,
                                          imageURL: DBLegendsImages.absolute(iconPath)))
        }

        var sides: [Int: [[Int]]] = [:]
        if let chars = root["chars"] as? [Any] {
            for c in chars {
                guard let arr = c as? [Any], arr.count >= 6, let id = (arr[0] as? NSNumber)?.intValue,
                      let sideArr = arr[5] as? [Any] else { continue }
                var list: [[Int]] = []
                for s in sideArr {
                    if let ids = s as? [Any] { list.append(ids.compactMap { ($0 as? NSNumber)?.intValue }) }
                }
                sides[id] = list
            }
        }
        return EquipmentParse(equipment: equipment, characterSides: sides, conditionNames: condNames)
    }

    // MARK: Page personnage (détails)

    struct CharacterDetail {
        var id: Int
        var tags: [String]
        var zAbility: ZAbility?
        var zenkai: ZenkaiAbility?
        var ultraTag: String?
        var element: ElementType?
    }

    static func parseCharacterPage(_ html: String) -> CharacterDetail? {
        guard let dataData = jsonBlock("data", in: html),
              let dataRoot = try? JSONSerialization.jsonObject(with: dataData) as? [String: Any],
              let first = dataRoot.values.first as? [String: Any],
              let id = (first["id"] as? NSNumber)?.intValue else { return nil }

        var abilities: [String: [Any]] = [:]
        if let abData = jsonBlock("ab", in: html),
           let abRoot = try? JSONSerialization.jsonObject(with: abData) as? [String: Any] {
            for (k, v) in abRoot { if let arr = v as? [Any] { abilities[k] = arr } }
        }
        var traitNames: [String: String] = [:]
        if let trData = jsonBlock("tr", in: html),
           let trRoot = try? JSONSerialization.jsonObject(with: trData) as? [String: Any] {
            for (k, v) in trRoot {
                if let arr = v as? [Any], let n = arr.first as? String { traitNames[k] = n }
            }
        }

        func text(_ id: Int) -> String? {
            guard id > 0, let arr = abilities[String(id)], arr.count > 1, let t = arr[1] as? String else { return nil }
            return t
        }
        func title(_ id: Int) -> String? {
            guard id > 0, let arr = abilities[String(id)], let t = arr.first as? String else { return nil }
            return t
        }

        let ab = first["ab"] as? [String: Any] ?? [:]
        func ids(_ key: String) -> [Int] {
            (ab[key] as? [Any])?.compactMap { ($0 as? NSNumber)?.intValue } ?? []
        }

        // Capacité Z : plus haut niveau disponible (IV si présent)
        var zAbility: ZAbility? = nil
        for zid in ids("z").reversed() {
            if let t = text(zid), let parsed = AbilityTextParser.parseZAbility(t) {
                zAbility = parsed
                break
            }
        }

        var zenkai: ZenkaiAbility? = nil
        for zid in ids("p").reversed() {
            if let t = text(zid), let parsed = AbilityTextParser.parseZenkai(t) {
                zenkai = parsed
                break
            }
        }

        var ultra: String? = nil
        if let rows = ab["u"] as? [Any] {
            for row in rows {
                guard let r = row as? [Any], r.count >= 3, let aid = (r[2] as? NSNumber)?.intValue else { continue }
                if let t = title(aid), let open = t.firstIndex(of: "("), let close = t.lastIndex(of: ")"), open < close {
                    let lower = t.lowercased()
                    if lower.contains("resonance") || lower.contains("résonance") || lower.contains("ultra") {
                        ultra = String(t[t.index(after: open)..<close]).trimmingCharacters(in: .whitespaces)
                    }
                }
            }
        }

        var tags: [String] = []
        if let tg = first["tg"] as? [Any] {
            for row in tg {
                guard let r = row as? [Any], r.count >= 3, let tid = (r[2] as? NSNumber)?.intValue else { continue }
                // forme 0 uniquement
                if let form = (r[0] as? NSNumber)?.intValue, form != 0 { continue }
                guard let n = traitNames[String(tid)], isDisplayTag(n, id: tid) else { continue }
                if !tags.contains(n) { tags.append(n) }
                for a in aliases(for: n) where !tags.contains(a) { tags.append(a) }
            }
        }

        var element: ElementType? = nil
        if let elName = first["el"] as? String { element = DBLegendsHTML.element(fromName: elName) }
        return CharacterDetail(id: id, tags: tags, zAbility: zAbility, zenkai: zenkai, ultraTag: ultra, element: element)
    }
}

// MARK: - Lecture des textes de capacités (anglais du site, français en secours)

enum AbilityTextParser {

    struct Clause {
        var percent: Double
        var targets: [String]
        var statsText: String
    }

    static func quotedNames(_ text: String) -> [String] {
        var names: [String] = []
        for m in DBLegendsHTML.matches("\"([^\"]+)\"", in: text) where m.count > 1 {
            var n = m[1]
            for prefix in ["Tag: ", "Episode: ", "Element: ", "Classe : ", "Épisode : ", "Episode : ", "Élément : "] {
                if n.hasPrefix(prefix) { n = String(n.dropFirst(prefix.count)) }
            }
            n = n.trimmingCharacters(in: .whitespaces)
            if !n.isEmpty && !names.contains(n) { names.append(n) }
        }
        // Format récent : {{ICN:ChaTag}}Saiyan or {{ICN:Epi}}Game Originals
        if names.isEmpty {
            for m in DBLegendsHTML.matches("\\{\\{ICN:[^}]*\\}\\}([^\\r\\n・]+)", in: text) where m.count > 1 {
                let chunk = m[1]
                for part in chunk.components(separatedBy: " or ") {
                    let n = part.trimmingCharacters(in: CharacterSet(charactersIn: " ,\r\n"))
                    if !n.isEmpty && !names.contains(n) { names.append(n) }
                }
            }
        }
        // Format français : « Classe : Saiyan »
        if names.isEmpty {
            for m in DBLegendsHTML.matches("«\\s*([^»]+?)\\s*»", in: text) where m.count > 1 {
                var n = m[1]
                if let colon = n.firstIndex(of: ":") { n = String(n[n.index(after: colon)...]) }
                n = n.trimmingCharacters(in: .whitespaces)
                if !n.isEmpty && !names.contains(n) { names.append(n) }
            }
        }
        return names
    }

    static func percents(_ text: String) -> [Double] {
        DBLegendsHTML.matches("(\\d+(?:\\.\\d+)?)\\s*%", in: text).compactMap { $0.count > 1 ? Double($0[1]) : nil }
    }

    /// Remplit un StatBuff à partir du texte décrivant les stats.
    static func stats(from text: String, percent: Double) -> StatBuff {
        let lower = text.lowercased()
        var s = StatBuff()
        let strike = lower.contains("strike") || lower.contains("physique")
        let blast = lower.contains("blast") || lower.contains("énergie") || lower.contains("energie")
        let attack = lower.contains("attack") || lower.contains("attaque")
        let defense = lower.contains("defense") || lower.contains("défense") || lower.contains("defence")
        let restoration = lower.contains("restoration") || lower.contains("restauration")
        let health = !restoration && (lower.contains("health") || lower.contains("vie") || lower.contains("santé"))
        let critical = lower.contains("critical") || lower.contains("critique")

        if health && !attack && !defense { s.maxHealth = percent }
        if critical && !attack && !defense { s.critical = percent }

        if strike && attack { s.strikeAttack = percent }
        if blast && attack { s.blastAttack = percent }
        if strike && defense { s.strikeDefense = percent }
        if blast && defense { s.blastDefense = percent }

        // "Strike & Blast Attack" : strike et blast détectés, attack détecté. OK.
        // Si seulement "Attack" sans strike/blast : les deux attaques.
        if attack && !strike && !blast {
            s.strikeAttack = percent
            s.blastAttack = percent
        }
        if defense && !strike && !blast && !attack {
            s.strikeDefense = percent
            s.blastDefense = percent
        }
        return s
    }

    static func parseZAbility(_ text: String) -> ZAbility? {
        let targets = quotedNames(text).filter { DBLegendsHTML.element(from: $0) == nil }
        let pcts = percents(text)
        guard let first = pcts.first else { return nil }

        // Cherche la portion de texte qui décrit les stats principales (ignore les bonus
        // secondaires de type "damage inflicted" placés avant).
        var buff = StatBuff()
        let sentences = text.replacingOccurrences(of: "\r", with: "\n")
        // Découpe grossière sur "and +" / lignes
        let parts = sentences.components(separatedBy: " and +")
        var applied = false
        for (i, part) in parts.enumerated() {
            if i > 0 && part.lowercased().contains("both") { continue }
            let pct = percents(part).first ?? (i == 0 ? first : nil)
            guard let p = pct else { continue }
            let st = stats(from: part, percent: p)
            if !st.isZero {
                buff += st
                applied = true
            }
        }
        if !applied {
            buff = stats(from: text, percent: first)
        }
        guard !buff.isZero || !targets.isEmpty else { return nil }
        var tags = targets
        for t in targets {
            for a in DBLegendsHTML.aliases(for: t) where !tags.contains(a) { tags.append(a) }
        }
        return ZAbility(targetTags: tags, buffs: buff, description: text.replacingOccurrences(of: "\r\n", with: " "))
    }

    static func parseZenkai(_ text: String) -> ZenkaiAbility? {
        let names = quotedNames(text)
        var element: ElementType? = nil
        var tag: String? = nil
        for n in names {
            if let e = DBLegendsHTML.element(from: n) {
                if element == nil { element = e }
            } else if tag == nil {
                tag = n
            }
        }
        guard let element = element, let tag = tag else { return nil }

        var buff = StatBuff()
        let lines = text.replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
        var foundLine = false
        for line in lines {
            guard let p = percents(line).first else { continue }
            let st = stats(from: line, percent: p)
            if !st.isZero {
                buff += st
                foundLine = true
            }
        }
        if !foundLine, let p = percents(text).first {
            buff = stats(from: text, percent: p)
        }
        guard !buff.isZero else { return nil }
        return ZenkaiAbility(targetElement: element, targetTag: tag, buffs: buff,
                             description: text.replacingOccurrences(of: "\r\n", with: " "))
    }
}

// MARK: - Vérification des équipements

struct EquipmentCheck: Identifiable, Hashable {
    let equipment: NetEquipment
    let compatible: Bool
    var id: Int { equipment.id }
}

enum EquipmentSynergy {

    /// Règle du site : un personnage peut équiper l'objet si l'une de ses formes possède
    /// tous les tags d'au moins un groupe de conditions (OU entre groupes, ET dans un groupe).
    static func canEquip(sides: [[Int]], equipment: NetEquipment) -> Bool {
        let groups = equipment.conditions.filter { !$0.isEmpty }
        if groups.isEmpty { return true }
        return sides.contains { side in
            let set = Set(side)
            return groups.contains { group in group.allSatisfy { set.contains($0) } }
        }
    }

    static func elementTagID(_ e: ElementType) -> Int {
        switch e {
        case .red: return 15000
        case .yellow: return 15001
        case .purple: return 15002
        case .green: return 15003
        case .blue: return 15004
        case .light: return 15070
        case .dark: return 15071
        }
    }

    static func styleTagID(_ s: BattleStyle) -> Int {
        switch s {
        case .melee: return 13002
        case .ranged: return 13003
        case .defense: return 13001
        case .support: return 13000
        }
    }

    /// Ensembles de tags utilisables pour un personnage de l'app.
    static func sides(for character: DBLCharacter, cache: DBLegendsCache?) -> [[Int]] {
        if let cache = cache, character.id.hasPrefix("net-"), let netID = Int(character.id.dropFirst(4)),
           let net = cache.characters.first(where: { $0.id == netID }) {
            let s = net.tagSides.filter { !$0.isEmpty }
            if !s.isEmpty { return s }
            if !net.tagIDs.isEmpty { return [net.tagIDs] }
        }
        // Personnage intégré ou personnalisé : reconstruction par noms de tags.
        guard let cache = cache else { return [] }
        var ids = Set<Int>()
        ids.insert(elementTagID(character.element))
        ids.insert(styleTagID(character.style))
        var lookup: [String: Int] = [:]
        for (k, v) in cache.tagNames { if let i = Int(k) { lookup[v.lowercased()] = i } }
        for eq in cache.equipment {
            for (gi, group) in eq.conditions.enumerated() where gi < eq.conditionLabels.count {
                for (li, label) in eq.conditionLabels[gi].enumerated() where li < group.count {
                    lookup[label.lowercased()] = group[li]
                }
            }
        }
        for tag in character.tags {
            var key = tag.lowercased()
            if key == "movies" { key = "sagas from the movies" }
            if let id = lookup[key] { ids.insert(id) }
        }
        if !character.code.isEmpty, let id = lookup[character.code.lowercased()] { ids.insert(id) }
        return [Array(ids)]
    }

    static func compatibleEquipment(for character: DBLCharacter, cache: DBLegendsCache?, limit: Int = 40) -> [NetEquipment] {
        guard let cache = cache else { return [] }
        let s = sides(for: character, cache: cache)
        guard !s.isEmpty else { return [] }
        let matched = cache.equipment.filter { canEquip(sides: s, equipment: $0) }
        if limit <= 0 || matched.count <= limit { return matched }
        return Array(matched.prefix(limit))
    }
}

// MARK: - Service de synchronisation

@MainActor
final class DBLegendsNetService: ObservableObject {
    @Published private(set) var cache: DBLegendsCache?
    @Published private(set) var isWorking = false
    @Published private(set) var statusMessage = ""
    @Published var lastError: String?

    static let charactersURL = URL(string: "https://dblegends.net/characters")!
    static let equipmentURL = URL(string: "https://dblegends.net/equipment")!

    init() {
        loadCache()
    }

    var characterCount: Int { cache?.characters.count ?? 0 }
    var equipmentCount: Int { cache?.equipment.count ?? 0 }
    var detailedCount: Int { cache?.characters.filter { $0.detailsLoaded }.count ?? 0 }

    var lastSyncText: String {
        guard let date = cache?.syncedAt else { return "Jamais synchronisé" }
        let f = DateFormatter()
        f.locale = Locale(identifier: "fr_FR")
        f.dateStyle = .medium
        f.timeStyle = .short
        return "Dernière synchro : " + f.string(from: date)
    }

    // MARK: Cache

    func loadCache() {
        guard let data = try? Data(contentsOf: TeamPersistence.syncedCacheURL) else { return }
        cache = try? JSONDecoder().decode(DBLegendsCache.self, from: data)
    }

    private func saveCache() {
        guard let cache = cache, let data = try? JSONEncoder().encode(cache) else { return }
        try? data.write(to: TeamPersistence.syncedCacheURL, options: .atomic)
    }

    // MARK: Réseau

    private func fetch(_ url: URL) async throws -> String {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) DBLTeamBuilder/1.0", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw DBLegendsNetError.badResponse(http.statusCode)
        }
        guard let html = String(data: data, encoding: .utf8) else { throw DBLegendsNetError.unreadable }
        return html
    }

    /// Synchronise le catalogue : liste des personnages (nom, couleur, rareté, tags) et équipements + conditions.
    func syncCatalog(store: CharacterStore) async {
        guard !isWorking else { return }
        isWorking = true
        lastError = nil
        defer { isWorking = false }
        do {
            statusMessage = "Téléchargement de la liste des personnages…"
            let charactersHTML = try await fetch(Self.charactersURL)
            statusMessage = "Téléchargement des équipements…"
            let equipmentHTML = try await fetch(Self.equipmentURL)

            var tagNames = DBLegendsHTML.parseTagDictionary(charactersPage: charactersHTML)
            let equipmentParse = DBLegendsHTML.parseEquipmentPage(equipmentHTML)
            if let ep = equipmentParse {
                for (k, v) in ep.conditionNames where tagNames[String(k)] == nil { tagNames[String(k)] = v }
            }
            var characters = DBLegendsHTML.parseCharacterList(charactersHTML, tagNames: tagNames)
            guard !characters.isEmpty else { throw DBLegendsNetError.nothingRecognized }

            if let ep = equipmentParse {
                for i in characters.indices {
                    if let sides = ep.characterSides[characters[i].id], !sides.isEmpty {
                        characters[i].tagSides = sides
                    }
                }
            }
            // Conserve les détails déjà chargés
            if let old = cache {
                let previous = Dictionary(old.characters.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
                for i in characters.indices {
                    if let p = previous[characters[i].id], p.detailsLoaded {
                        characters[i].zAbility = p.zAbility
                        characters[i].zenkaiAbility = p.zenkaiAbility
                        characters[i].ultraAbilityTag = p.ultraAbilityTag
                        characters[i].detailsLoaded = true
                        if !p.tags.isEmpty { characters[i].tags = p.tags }
                    }
                }
            }
            cache = DBLegendsCache(syncedAt: Date(),
                                   characters: characters,
                                   equipment: equipmentParse?.equipment ?? cache?.equipment ?? [],
                                   tagNames: tagNames)
            saveCache()
            store.reloadSyncedCharacters()
            statusMessage = "\(characters.count) personnages et \(cache?.equipment.count ?? 0) équipements synchronisés."
        } catch {
            lastError = error.localizedDescription
            statusMessage = cache == nil ? "Échec de la synchronisation." : "Échec : les données en cache restent disponibles hors ligne."
        }
    }

    /// Charge les Capacités Z / Zenkai / Ultra depuis les pages personnages.
    func loadDetails(forNetIDs ids: [Int], store: CharacterStore) async {
        guard !isWorking, cache != nil else { return }
        isWorking = true
        lastError = nil
        defer { isWorking = false }
        var done = 0
        var failed = 0
        for id in ids {
            if Task.isCancelled { break }
            statusMessage = "Détails \(done + failed + 1)/\(ids.count)…"
            do {
                let html = try await fetch(URL(string: "https://dblegends.net/character/\(id)")!)
                if let detail = DBLegendsHTML.parseCharacterPage(html) {
                    apply(detail)
                    done += 1
                } else {
                    failed += 1
                }
            } catch {
                failed += 1
                lastError = error.localizedDescription
            }
            try? await Task.sleep(nanoseconds: 250_000_000)
        }
        if var c = cache {
            c.syncedAt = Date()
            cache = c
        }
        saveCache()
        store.reloadSyncedCharacters()
        statusMessage = "Détails chargés : \(done)" + (failed > 0 ? ", échecs : \(failed)" : "") + "."
    }

    private func apply(_ detail: DBLegendsHTML.CharacterDetail) {
        guard var c = cache, let index = c.characters.firstIndex(where: { $0.id == detail.id }) else { return }
        c.characters[index].zAbility = detail.zAbility
        c.characters[index].zenkaiAbility = detail.zenkai
        c.characters[index].ultraAbilityTag = detail.ultraTag
        if !detail.tags.isEmpty { c.characters[index].tags = detail.tags }
        c.characters[index].detailsLoaded = true
        cache = c
    }

    /// Identifiants dblegends.net des personnages synchronisés présents dans l'équipe.
    func netIDs(in team: SavedTeam?) -> [Int] {
        guard let team = team else { return [] }
        return team.slots.compactMap { id -> Int? in
            guard let id = id, id.hasPrefix("net-") else { return nil }
            return Int(id.dropFirst(4))
        }
    }

    /// Importe une page personnage (URL), ou un contenu HTML / JSON collé.
    /// - URL https://dblegends.net/character/ID : télécharge et lit la page.
    /// - HTML d'une page personnage : lit les blocs JSON intégrés.
    /// - HTML de la liste /characters ou /equipment : met à jour le catalogue.
    /// - JSON : instantané du cache exporté par cette app.
    func importContent(_ input: String, store: CharacterStore) async {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        lastError = nil

        if trimmed.hasPrefix("{") {
            if let data = trimmed.data(using: .utf8), let imported = try? JSONDecoder().decode(DBLegendsCache.self, from: data) {
                cache = imported
                saveCache()
                store.reloadSyncedCharacters()
                statusMessage = "Instantané importé : \(imported.characters.count) personnages, \(imported.equipment.count) équipements."
            } else {
                lastError = "JSON non reconnu. Seul un instantané exporté par l'app peut être importé ainsi."
            }
            return
        }

        if trimmed.lowercased().hasPrefix("http") {
            guard let url = URL(string: trimmed), let host = url.host, host.hasSuffix("dblegends.net") else {
                lastError = DBLegendsNetError.invalidURL.localizedDescription
                return
            }
            isWorking = true
            defer { isWorking = false }
            do {
                statusMessage = "Téléchargement de la page…"
                let html = try await fetch(url)
                try ingest(html: html, store: store)
            } catch {
                lastError = error.localizedDescription
            }
            return
        }

        do {
            try ingest(html: trimmed, store: store)
        } catch {
            lastError = error.localizedDescription
        }
    }

    private func ingest(html: String, store: CharacterStore) throws {
        if let detail = DBLegendsHTML.parseCharacterPage(html) {
            if cache == nil {
                cache = DBLegendsCache(syncedAt: Date(), characters: [], equipment: [], tagNames: [:])
            }
            if cache?.characters.contains(where: { $0.id == detail.id }) == true {
                apply(detail)
            } else {
                // Personnage absent du catalogue : crée une entrée minimale.
                let net = NetCharacter(id: detail.id, name: "Personnage #\(detail.id)", code: "", element: detail.element ?? .red,
                                       rarity: detail.ultraTag != nil ? .ultra : .sparking, isLegendsLimited: false, hasZenkai: detail.zenkai != nil,
                                       style: .melee, tagIDs: [], tagSides: [], tags: detail.tags,
                                       zAbility: detail.zAbility, zenkaiAbility: detail.zenkai, ultraAbilityTag: detail.ultraTag,
                                       detailsLoaded: true, imageURL: nil)
                cache?.characters.append(net)
            }
            saveCache()
            store.reloadSyncedCharacters()
            statusMessage = "Page personnage #\(detail.id) importée."
            return
        }
        if html.contains("eqdata") , let ep = DBLegendsHTML.parseEquipmentPage(html) {
            var c = cache ?? DBLegendsCache(syncedAt: Date(), characters: [], equipment: [], tagNames: [:])
            c.equipment = ep.equipment
            for (k, v) in ep.conditionNames { c.tagNames[String(k)] = v }
            c.syncedAt = Date()
            cache = c
            saveCache()
            statusMessage = "\(ep.equipment.count) équipements importés."
            return
        }
        if html.contains("chara-list") {
            let names = DBLegendsHTML.parseTagDictionary(charactersPage: html)
            let chars = DBLegendsHTML.parseCharacterList(html, tagNames: names)
            guard !chars.isEmpty else { throw DBLegendsNetError.nothingRecognized }
            var c = cache ?? DBLegendsCache(syncedAt: Date(), characters: [], equipment: [], tagNames: [:])
            c.characters = chars
            for (k, v) in names { c.tagNames[k] = v }
            c.syncedAt = Date()
            cache = c
            saveCache()
            store.reloadSyncedCharacters()
            statusMessage = "\(chars.count) personnages importés."
            return
        }
        throw DBLegendsNetError.nothingRecognized
    }

    /// Exporte le cache en JSON (pour sauvegarde ou transfert).
    func exportSnapshot() -> String? {
        guard let cache = cache else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(cache) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
