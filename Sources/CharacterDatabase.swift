import Foundation
import Combine

// MARK: - Tags connus

enum DBLTags {
    static let all: [String] = [
        "Saiyan", "Fusion Warrior", "Son Family", "Vegeta Family", "God Ki", "Future",
        "Hybrid Saiyan", "GT", "Powerful Opponent", "Movies", "Regeneration", "Universe Rep",
        "Super Warrior", "Android", "Rival Universe", "Frieza Force", "Lineage of Evil",
        "Girls", "Majin Buu Saga", "Super Saiyan", "Super Saiyan 2", "Super Saiyan 3",
        "Super Saiyan 4", "Super Saiyan God SS", "Potara", "Fusion", "Daima", "Mini"
    ]
}

// MARK: - Roster intégré

enum CharacterDatabase {

    // Raccourcis de construction
    private static func z(_ tags: [String], sa: Double = 0, ba: Double = 0, sd: Double = 0, bd: Double = 0, hp: Double = 0, cr: Double = 0) -> ZAbility {
        ZAbility(targetTags: tags, buffs: StatBuff(strikeAttack: sa, blastAttack: ba, strikeDefense: sd, blastDefense: bd, maxHealth: hp, critical: cr))
    }

    private static func zk(_ element: ElementType, _ tag: String, sa: Double = 0, ba: Double = 0, sd: Double = 0, bd: Double = 0, hp: Double = 0, cr: Double = 0) -> ZenkaiAbility {
        ZenkaiAbility(targetElement: element, targetTag: tag, buffs: StatBuff(strikeAttack: sa, blastAttack: ba, strikeDefense: sd, blastDefense: bd, maxHealth: hp, critical: cr))
    }

    private static let strikeEquips = ["Équipement Strike Attack / Strike Defense", "Équipement Critical", "Équipement dégâts Strike"]
    private static let blastEquips = ["Équipement Blast Attack / Blast Defense", "Équipement Critical", "Équipement dégâts Blast"]
    private static let defenseEquips = ["Équipement Max Health", "Équipement Strike & Blast Defense", "Équipement réduction des dégâts"]
    private static let benchEquips = ["Équipement Max Health", "Équipement défensif", "Équipement utilitaire (banc)"]

    /// Roster de départ (~30 unités). Les valeurs de Capacité Z / Zenkai sont des valeurs
    /// indicatives de niveau maximum ; ajoute tes propres unités ou variantes via
    /// « Créer un perso personnalisé ».
    static let builtIn: [DBLCharacter] = [
        // MARK: LEGEND (LR) — rareté ajoutée le 11 février 2026
        DBLCharacter(id: "lr-super-vegito", code: "DBL92-01L", name: "LR Super Vegito",
                     rarity: .legend, element: .purple, style: .melee,
                     tags: ["Saiyan", "Super Saiyan", "Fusion Warrior", "Fusion", "Potara", "Majin Buu Saga"],
                     zAbility: z(["Fusion Warrior", "Saiyan", "Majin Buu Saga"], sa: 38, sd: 38, ba: 18),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "lr-piccolo-kami", code: "DBL92-03L", name: "LR Piccolo (Fusion avec Kami)",
                     rarity: .legend, element: .blue, style: .ranged,
                     tags: ["Regeneration", "Super Warrior", "Namekian"],
                     zAbility: z(["Regeneration", "Super Warrior"], ba: 38, sd: 38, bd: 18),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "lr-ssgss-kaioken-goku", code: "DBL98-01L", name: "LR Super Saiyan God SS Kaioken Goku",
                     rarity: .legend, element: .purple, style: .melee,
                     tags: ["Saiyan", "Son Family", "God Ki", "Super Saiyan God SS", "Universe Rep"],
                     zAbility: z(["Universe Rep", "God Ki", "Saiyan"], sa: 38, sd: 38, ba: 18),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "lr-goku-birdku", code: "DBL99-01L", name: "LR Goku",
                     rarity: .legend, element: .blue, style: .melee,
                     tags: ["Saiyan", "Son Family", "Movies"],
                     zAbility: z(["Movies", "Son Family", "Saiyan"], sa: 38, ba: 38, sd: 18),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "lr-goku-black-rose-usv", code: "DBL94-04L", name: "LR Super Saiyan Rosé Ultra Supervillain Goku Black",
                     rarity: .legend, element: .blue, style: .melee,
                     tags: ["Saiyan", "Future", "God Ki", "Powerful Opponent"],
                     zAbility: z(["God Ki", "Future", "Powerful Opponent"], sa: 38, sd: 38, bd: 18),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "lr-broly-fury", code: "DBL95-02L", name: "LR Broly: Fury",
                     rarity: .legend, element: .green, style: .defense,
                     tags: ["Saiyan", "Frieza Force", "Powerful Opponent", "Movies"],
                     zAbility: z(["Movies", "Powerful Opponent", "Saiyan"], sd: 38, bd: 38, sa: 18),
                     recommendedEquips: defenseEquips),

        // MARK: ULTRA
        DBLCharacter(id: "ul-ssj4-gogeta", code: "UL-SSJ4-GOGETA", name: "ULTRA Super Saiyan 4 Gogeta",
                     rarity: .ultra, element: .purple, style: .melee,
                     tags: ["Saiyan", "GT", "Fusion Warrior", "Fusion", "Super Saiyan 4"],
                     zAbility: z(["Fusion Warrior", "GT"], sa: 42, ba: 42),
                     ultraAbilityTag: "Fusion Warrior", recommendedEquips: strikeEquips),

        DBLCharacter(id: "ul-vegito-blue", code: "UL-VEGITO-BLUE", name: "ULTRA Super Saiyan God SS Vegito",
                     rarity: .ultra, element: .red, style: .melee,
                     tags: ["Saiyan", "Future", "Potara", "Fusion Warrior", "Fusion", "God Ki", "Super Saiyan God SS"],
                     zAbility: z(["Fusion Warrior", "Future"], sa: 42, sd: 42),
                     ultraAbilityTag: "Fusion Warrior", recommendedEquips: strikeEquips),

        DBLCharacter(id: "ul-ui-sign-goku", code: "UL-UI-SIGN", name: "ULTRA Ultra Instinct -Sign- Goku",
                     rarity: .ultra, element: .yellow, style: .ranged,
                     tags: ["Saiyan", "Son Family", "God Ki", "Universe Rep", "Rival Universe"],
                     zAbility: z(["Universe Rep", "Son Family", "God Ki"], sa: 40, ba: 40),
                     ultraAbilityTag: "Universe Rep", recommendedEquips: blastEquips),

        DBLCharacter(id: "ul-ssj2-gohan", code: "UL-SSJ2-GOHAN", name: "ULTRA Super Saiyan 2 Gohan (Youth)",
                     rarity: .ultra, element: .green, style: .ranged,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2"],
                     zAbility: z(["Hybrid Saiyan", "Son Family"], ba: 42, bd: 42),
                     ultraAbilityTag: "Hybrid Saiyan", recommendedEquips: blastEquips),

        DBLCharacter(id: "ul-golden-frieza", code: "UL-GOLDEN-FRIEZA", name: "ULTRA Golden Frieza",
                     rarity: .ultra, element: .purple, style: .melee,
                     tags: ["Frieza Force", "Lineage of Evil", "Powerful Opponent", "Movies"],
                     zAbility: z(["Powerful Opponent", "Movies"], sa: 42, sd: 42),
                     ultraAbilityTag: "Powerful Opponent", recommendedEquips: strikeEquips),

        DBLCharacter(id: "ul-super-vegito", code: "UL-SUPER-VEGITO", name: "ULTRA Super Vegito",
                     rarity: .ultra, element: .yellow, style: .defense,
                     tags: ["Saiyan", "Potara", "Fusion Warrior", "Fusion", "Majin Buu Saga"],
                     zAbility: z(["Fusion Warrior", "Saiyan"], sd: 40, bd: 40),
                     ultraAbilityTag: "Fusion Warrior", recommendedEquips: defenseEquips),

        // MARK: Legends Limited
        DBLCharacter(id: "ll-ui-goku", code: "LL-UI-GOKU", name: "LL Ultra Instinct Goku",
                     rarity: .legendsLimited, element: .red, style: .melee,
                     tags: ["Saiyan", "Son Family", "God Ki", "Universe Rep", "Rival Universe"],
                     zAbility: z(["Son Family", "God Ki", "Universe Rep"], sa: 40, ba: 40),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "ll-gogeta-blue", code: "LL-GOGETA-BLUE", name: "LL Super Saiyan God SS Gogeta",
                     rarity: .legendsLimited, element: .green, style: .melee,
                     tags: ["Saiyan", "Fusion Warrior", "Fusion", "God Ki", "Super Saiyan God SS", "Movies"],
                     zAbility: z(["Fusion Warrior", "Movies", "God Ki"], sa: 38, ba: 38),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "ll-future-gohan", code: "LL-FUTURE-GOHAN", name: "LL Gohan (Future)",
                     rarity: .legendsLimited, element: .yellow, style: .defense,
                     tags: ["Hybrid Saiyan", "Son Family", "Future"],
                     zAbility: z(["Future", "Hybrid Saiyan", "Son Family"], sd: 35, bd: 35, hp: 20),
                     recommendedEquips: defenseEquips),

        DBLCharacter(id: "ll-majin-vegeta", code: "LL-MAJIN-VEGETA", name: "LL Majin Vegeta",
                     rarity: .legendsLimited, element: .purple, style: .melee,
                     tags: ["Saiyan", "Vegeta Family", "Powerful Opponent", "Majin Buu Saga"],
                     zAbility: z(["Vegeta Family", "Powerful Opponent", "Saiyan"], sa: 40, sd: 35),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "ll-ssj4-goku", code: "LL-SSJ4-GOKU", name: "LL Super Saiyan 4 Goku",
                     rarity: .legendsLimited, element: .red, style: .melee,
                     tags: ["Saiyan", "Son Family", "GT", "Super Saiyan 4"],
                     zAbility: z(["GT", "Son Family", "Saiyan"], sa: 40, ba: 35),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "ll-ssj2-gohan-youth", code: "LL-SSJ2-GOHAN", name: "LL Super Saiyan 2 Gohan (Youth)",
                     rarity: .legendsLimited, element: .blue, style: .ranged,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2"],
                     zAbility: z(["Hybrid Saiyan", "Son Family"], ba: 40, bd: 35),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "ll-jiren", code: "LL-JIREN", name: "LL Jiren",
                     rarity: .legendsLimited, element: .red, style: .defense,
                     tags: ["Rival Universe", "Universe Rep", "Powerful Opponent"],
                     zAbility: z(["Rival Universe", "Powerful Opponent"], sd: 38, bd: 38),
                     recommendedEquips: defenseEquips),

        DBLCharacter(id: "ll-android-17", code: "LL-SUPER-17", name: "LL Super #17",
                     rarity: .legendsLimited, element: .green, style: .ranged,
                     tags: ["Android", "GT", "Regeneration", "Fusion"],
                     zAbility: z(["Android", "GT", "Regeneration"], ba: 38, bd: 35),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "ll-fused-zamasu", code: "LL-FUSED-ZAMASU", name: "LL Fused Zamasu",
                     rarity: .legendsLimited, element: .blue, style: .ranged,
                     tags: ["Future", "God Ki", "Regeneration", "Powerful Opponent", "Fusion"],
                     zAbility: z(["Future", "God Ki", "Regeneration"], ba: 38, sd: 35),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "ll-broly", code: "LL-BROLY", name: "LL Broly (DBS)",
                     rarity: .legendsLimited, element: .purple, style: .melee,
                     tags: ["Saiyan", "Powerful Opponent", "Movies"],
                     zAbility: z(["Movies", "Powerful Opponent", "Saiyan"], sa: 40, sd: 35),
                     recommendedEquips: strikeEquips),

        // MARK: Sparking / bancs Zenkai
        DBLCharacter(id: "zk-ssj3-goku-grn", code: "SP-SSJ3-GOKU-GRN", name: "Super Saiyan 3 Goku (GRN, Zenkai)",
                     rarity: .sparking, element: .green, style: .melee,
                     tags: ["Saiyan", "Son Family", "Super Saiyan 3"],
                     zAbility: z(["Saiyan", "Son Family"], sa: 30, ba: 25),
                     zenkaiAbility: zk(.green, "Saiyan", sa: 35, ba: 30),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-super-vegito-pur", code: "SP-SUPER-VEGITO-PUR", name: "Super Vegito (PUR, Zenkai)",
                     rarity: .sparking, element: .purple, style: .defense,
                     tags: ["Saiyan", "Potara", "Fusion Warrior", "Fusion", "Majin Buu Saga"],
                     zAbility: z(["Fusion Warrior", "Saiyan"], sd: 30, bd: 30),
                     zenkaiAbility: zk(.purple, "Fusion Warrior", sd: 30, bd: 30, hp: 20),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-bardock-blu", code: "SP-BARDOCK-BLU", name: "Bardock (BLU, Zenkai)",
                     rarity: .sparking, element: .blue, style: .melee,
                     tags: ["Saiyan", "Super Saiyan"],
                     zAbility: z(["Saiyan"], sa: 28, sd: 25),
                     zenkaiAbility: zk(.blue, "Saiyan", sa: 35, sd: 25),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-ssj2-gohan-red", code: "SP-SSJ2-GOHAN-RED", name: "Super Saiyan 2 Gohan (RED, Zenkai)",
                     rarity: .sparking, element: .red, style: .ranged,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2"],
                     zAbility: z(["Hybrid Saiyan", "Son Family"], ba: 30, bd: 25),
                     zenkaiAbility: zk(.red, "Hybrid Saiyan", ba: 35, bd: 25),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-broly-blu", code: "SP-BROLY-BLU", name: "Broly (BLU, Zenkai)",
                     rarity: .sparking, element: .blue, style: .melee,
                     tags: ["Saiyan", "Powerful Opponent", "Movies"],
                     zAbility: z(["Powerful Opponent", "Movies"], sa: 30, sd: 25),
                     zenkaiAbility: zk(.blue, "Powerful Opponent", sa: 35, sd: 25),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-zamasu-pur", code: "SP-ZAMASU-PUR", name: "Zamasu (PUR, Zenkai)",
                     rarity: .sparking, element: .purple, style: .ranged,
                     tags: ["Future", "God Ki", "Regeneration"],
                     zAbility: z(["Future", "God Ki", "Regeneration"], ba: 28, bd: 25),
                     zenkaiAbility: zk(.purple, "Future", ba: 30, bd: 25, hp: 15),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "zk-gotenks-yel", code: "SP-GOTENKS-YEL", name: "Gotenks (YEL, Zenkai) — banc HP",
                     rarity: .sparking, element: .yellow, style: .ranged,
                     tags: ["Fusion Warrior", "Fusion", "Hybrid Saiyan", "Son Family"],
                     zAbility: z(["Fusion Warrior", "Hybrid Saiyan"], hp: 30),
                     zenkaiAbility: zk(.yellow, "Fusion Warrior", sa: 25, ba: 25, hp: 20),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "sp-shallot", code: "SP-SHALLOT", name: "Shallot (banc HP)",
                     rarity: .sparking, element: .blue, style: .melee,
                     tags: ["Saiyan", "Super Warrior"],
                     zAbility: z(["Saiyan", "Super Warrior"], sd: 15, bd: 15, hp: 25),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "ex-pan", code: "EX-PAN", name: "Pan (EX, banc HP)",
                     rarity: .extreme, element: .yellow, style: .support,
                     tags: ["Hybrid Saiyan", "Son Family", "Girls", "GT"],
                     zAbility: z(["Hybrid Saiyan", "Girls", "GT"], hp: 28),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "ex-mai", code: "EX-MAI", name: "Mai (EX, banc HP)",
                     rarity: .extreme, element: .green, style: .support,
                     tags: ["Future", "Girls"],
                     zAbility: z(["Future", "Girls"], hp: 28),
                     recommendedEquips: benchEquips),

        DBLCharacter(id: "sp-android-21", code: "SP-ANDROID-21", name: "Android #21",
                     rarity: .sparking, element: .red, style: .ranged,
                     tags: ["Android", "Regeneration", "Girls", "Powerful Opponent"],
                     zAbility: z(["Regeneration", "Android", "Girls"], ba: 32, hp: 18),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "sp-hit", code: "SP-HIT", name: "Hit",
                     rarity: .sparking, element: .purple, style: .melee,
                     tags: ["Rival Universe", "Universe Rep"],
                     zAbility: z(["Rival Universe", "Universe Rep"], sa: 32, sd: 28),
                     recommendedEquips: strikeEquips),

        DBLCharacter(id: "sp-baby-vegeta", code: "SP-BABY-VEGETA", name: "Super Baby 2",
                     rarity: .sparking, element: .green, style: .ranged,
                     tags: ["GT", "Regeneration", "Powerful Opponent"],
                     zAbility: z(["GT", "Regeneration", "Powerful Opponent"], ba: 32, bd: 28),
                     recommendedEquips: blastEquips),

        DBLCharacter(id: "sp-ssj-trunks-future", code: "SP-SSJ-TRUNKS-FUTURE", name: "Super Saiyan Trunks (Future)",
                     rarity: .sparking, element: .blue, style: .melee,
                     tags: ["Hybrid Saiyan", "Future", "Vegeta Family", "Super Saiyan"],
                     zAbility: z(["Future", "Hybrid Saiyan", "Vegeta Family"], sa: 30, sd: 25, hp: 15),
                     recommendedEquips: strikeEquips),
    ].map { character in
        var copy = character
        if let portrait = portraitCatalog[character.id] {
            copy.dblegendsId = portrait.id
            copy.imageURL = portrait.url
            if copy.code.hasPrefix("UL-") || copy.code.hasPrefix("LL-") || copy.code.hasPrefix("SP-") || copy.code.hasPrefix("EX-") {
                copy.code = portrait.code
            }
        }
        return copy
    }

    /// Portraits vérifiés sur https://dblegends.net/characters (HTTP 200, image/webp).
    private static let portraitCatalog: [String: (id: Int, code: String, url: String)] = [
        "lr-super-vegito": (717, "DBL92-01L", "https://dblegends.net/assets/card_icons/BChaIco_0717_VegitoSV_717.webp"),
        "lr-piccolo-kami": (719, "DBL92-03L", "https://dblegends.net/assets/card_icons/BChaIco_0719_Piccolo_719.webp"),
        "lr-ssgss-kaioken-goku": (738, "DBL98-01L", "https://dblegends.net/assets/card_icons/BChaIco_0738_GokuSSGSSKAIOU_738.webp"),
        "lr-goku-birdku": (742, "DBL99-01L", "https://dblegends.net/assets/card_icons/BChaIco_0742_Goku_742.webp"),
        "lr-goku-black-rose-usv": (726, "DBL94-04L", "https://dblegends.net/assets/card_icons/BChaIco_0726_GokuBlackXV2_726.webp"),
        "lr-broly-fury": (730, "DBL95-02L", "https://dblegends.net/assets/card_icons/BChaIco_0730_BrolyB_730.webp"),
        "ul-ssj4-gogeta": (621, "DBL73-01U", "https://dblegends.net/assets/card_icons/BChaIco_0621_GogetaSS4_621.webp"),
        "ul-vegito-blue": (554, "DBL61-01U", "https://dblegends.net/assets/card_icons/BChaIco_0554_VegitoSSGSS_554.webp"),
        "ul-ui-sign-goku": (586, "DBL66-04U", "https://dblegends.net/assets/card_icons/BChaIco_0586_GokuUIS_586.webp"),
        "ul-ssj2-gohan": (599, "DBL68-03U", "https://dblegends.net/assets/card_icons/BChaIco_0599_GohanTeenSS2_599.webp"),
        "ul-golden-frieza": (603, "DBL69-03U", "https://dblegends.net/assets/card_icons/BChaIco_0603_FriezaGold_603.webp"),
        "ul-super-vegito": (487, "DBL49-01U", "https://dblegends.net/assets/card_icons/BChaIco_0487_VegitoSV_487.webp"),
        "ll-ui-goku": (477, "DBL47-01S", "https://dblegends.net/assets/card_icons/BChaIco_0477_GokuUI_477.webp"),
        "ll-gogeta-blue": (285, "DBL30-01S", "https://dblegends.net/assets/card_icons/BChaIco_0285_Gtb_285.webp"),
        "ll-future-gohan": (375, "DBL31-01S", "https://dblegends.net/assets/card_icons/BChaIco_0375_GohanFSS1_375.webp"),
        "ll-majin-vegeta": (486, "DBL-EVT-51S", "https://dblegends.net/assets/card_icons/BChaIco_0486_VegetaM_486.webp"),
        "ll-ssj4-goku": (388, "DBL34-01S", "https://dblegends.net/assets/card_icons/BChaIco_0388_GokuSS4_388.webp"),
        "ll-ssj2-gohan-youth": (710, "DBL90-02S", "https://dblegends.net/assets/card_icons/BChaIco_0710_GohanTeenSS2_710.webp"),
        "ll-jiren": (462, "DBL44-01S", "https://dblegends.net/assets/card_icons/BChaIco_0462_JirenFP_462.webp"),
        "ll-android-17": (595, "DBL67-05S", "https://dblegends.net/assets/card_icons/BChaIco_0595_Super17_595.webp"),
        "ll-fused-zamasu": (661, "DBL79-04S", "https://dblegends.net/assets/card_icons/BChaIco_0661_ZamasM_661.webp"),
        "ll-broly": (495, "DBL51-03U", "https://dblegends.net/assets/card_icons/BChaIco_0495_BrolySS1_495.webp"),
        "zk-ssj3-goku-grn": (251, "DBL17-05S", "https://dblegends.net/assets/card_icons/BChaIco_0251_GokuSS3_251.webp"),
        "zk-super-vegito-pur": (224, "DBL13-03S", "https://dblegends.net/assets/card_icons/BChaIco_0224_VegitoSV_224.webp"),
        "zk-bardock-blu": (151, "DBL07-04S", "https://dblegends.net/assets/card_icons/BChaIco_0151_BardockSS1_151.webp"),
        "zk-ssj2-gohan-red": (191, "DBL10-06S", "https://dblegends.net/assets/card_icons/BChaIco_0191_GohanTeenSS2_191.webp"),
        "zk-broly-blu": (600, "DBL-EVT-80S", "https://dblegends.net/assets/card_icons/BChaIco_0600_BrolyB_600.webp"),
        "zk-zamasu-pur": (320, "DBL24-08S", "https://dblegends.net/assets/card_icons/BChaIco_0320_ZamasM_320.webp"),
        "zk-gotenks-yel": (580, "DBL65-03S", "https://dblegends.net/assets/card_icons/BChaIco_0580_GotenksSH_580.webp"),
        "sp-shallot": (19800, "DBL00-01", "https://dblegends.net/assets/card_icons/BChaIco_9800_Shallot_01.webp"),
        "ex-pan": (85, "DBL04-12E", "https://dblegends.net/assets/card_icons/BChaIco_0085_Pan_03.webp"),
        "ex-mai": (51, "DBL08-03S", "https://dblegends.net/assets/card_icons/BChaIco_0051_MaiFuture_01.webp"),
        "sp-android-21": (299, "DBL-EVT-42S", "https://dblegends.net/assets/card_icons/BChaIco_0299_Android21_299.webp"),
        "sp-hit": (337, "DBL33-04S", "https://dblegends.net/assets/card_icons/BChaIco_0337_Hit_337.webp"),
        "sp-baby-vegeta": (296, "DBL21-02S", "https://dblegends.net/assets/card_icons/BChaIco_0296_VegetaBaby_296.webp"),
        "sp-ssj-trunks-future": (451, "DBL41-02S", "https://dblegends.net/assets/card_icons/BChaIco_0451_TrunksFutureSS1_451.webp")
    ]

    /// Équipe d'exemple créée au premier lancement.
    static let sampleTeamSlots: [String] = [
        "ul-ssj4-gogeta", "ul-vegito-blue", "ll-gogeta-blue",
        "zk-gotenks-yel", "zk-super-vegito-pur", "ex-pan"
    ]
}

// MARK: - Persistance

enum TeamPersistence {
    static let customKey = "dblteambuilder.customCharacters"
    static let teamsKey = "dblteambuilder.savedTeams"
    static let activeTeamKey = "dblteambuilder.activeTeamID"
    static let hudFlagKey = "dblteambuilder.openHUD"
    static let ownedKey = "dblteambuilder.ownedCharacters"

    /// Fichier de cache local des données synchronisées depuis dblegends.net.
    static var syncedCacheURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent("DBLTeamBuilder", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("dblegends-cache.json")
    }

    static func loadSyncedCharacters() -> [DBLCharacter] {
        guard let data = try? Data(contentsOf: syncedCacheURL),
              let cache = try? JSONDecoder().decode(DBLegendsCache.self, from: data) else { return [] }
        return cache.characters.map { $0.asDBLCharacter() }
    }

    static func loadOwnedIDs() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: ownedKey) ?? [])
    }

    static func saveOwnedIDs(_ ids: Set<String>) {
        UserDefaults.standard.set(Array(ids).sorted(), forKey: ownedKey)
    }

    static func loadCustomCharacters() -> [DBLCharacter] {
        guard let data = UserDefaults.standard.data(forKey: customKey) else { return [] }
        return (try? JSONDecoder().decode([DBLCharacter].self, from: data)) ?? []
    }

    static func saveCustomCharacters(_ characters: [DBLCharacter]) {
        if let data = try? JSONEncoder().encode(characters) {
            UserDefaults.standard.set(data, forKey: customKey)
        }
    }

    static func loadTeams() -> [SavedTeam] {
        guard let data = UserDefaults.standard.data(forKey: teamsKey) else { return [] }
        return (try? JSONDecoder().decode([SavedTeam].self, from: data)) ?? []
    }

    static func saveTeams(_ teams: [SavedTeam]) {
        if let data = try? JSONEncoder().encode(teams) {
            UserDefaults.standard.set(data, forKey: teamsKey)
        }
    }

    static func loadActiveTeamID() -> UUID? {
        guard let raw = UserDefaults.standard.string(forKey: activeTeamKey) else { return nil }
        return UUID(uuidString: raw)
    }

    static func saveActiveTeamID(_ id: UUID?) {
        if let id { UserDefaults.standard.set(id.uuidString, forKey: activeTeamKey) }
        else { UserDefaults.standard.removeObject(forKey: activeTeamKey) }
    }

    /// Tous les personnages (intégrés + synchronisés dblegends.net + personnalisés),
    /// lisible hors de l'interface (App Intents).
    static func allCharacters() -> [DBLCharacter] {
        CharacterDatabase.builtIn + loadSyncedCharacters() + loadCustomCharacters()
    }

    static func activeTeam() -> SavedTeam? {
        let teams = loadTeams()
        if let id = loadActiveTeamID(), let team = teams.first(where: { $0.id == id }) { return team }
        return teams.first
    }
}

// MARK: - Store observable

@MainActor
final class CharacterStore: ObservableObject {
    @Published private(set) var customCharacters: [DBLCharacter] = []
    /// Personnages importés depuis dblegends.net (cache local, disponible hors ligne).
    @Published private(set) var syncedCharacters: [DBLCharacter] = []
    /// « Ma Box » : identifiants des personnages possédés.
    @Published private(set) var ownedIDs: Set<String> = []
    @Published private(set) var teams: [SavedTeam] = []
    @Published var activeTeamID: UUID? {
        didSet { TeamPersistence.saveActiveTeamID(activeTeamID) }
    }

    init() {
        customCharacters = TeamPersistence.loadCustomCharacters()
        syncedCharacters = TeamPersistence.loadSyncedCharacters()
        ownedIDs = TeamPersistence.loadOwnedIDs()
        teams = TeamPersistence.loadTeams()
        if teams.isEmpty {
            let sample = SavedTeam(name: "Fusion Warrior",
                                   leaderId: CharacterDatabase.sampleTeamSlots.first,
                                   memberIds: CharacterDatabase.sampleTeamSlots)
            teams = [sample]
            TeamPersistence.saveTeams(teams)
        }
        let stored = TeamPersistence.loadActiveTeamID()
        if let stored, teams.contains(where: { $0.id == stored }) {
            activeTeamID = stored
        } else {
            activeTeamID = teams.first?.id
        }
    }

    var allCharacters: [DBLCharacter] {
        CharacterDatabase.builtIn + syncedCharacters + customCharacters
    }

    /// Recharge les personnages synchronisés depuis le cache disque.
    func reloadSyncedCharacters() {
        syncedCharacters = TeamPersistence.loadSyncedCharacters()
    }

    // MARK: Ma Box

    func isOwned(_ id: String) -> Bool { ownedIDs.contains(id) }

    func setOwned(_ id: String, _ owned: Bool) {
        if owned { ownedIDs.insert(id) } else { ownedIDs.remove(id) }
        TeamPersistence.saveOwnedIDs(ownedIDs)
    }

    func toggleOwned(_ id: String) {
        setOwned(id, !ownedIDs.contains(id))
    }

    func addToBox(_ ids: [String]) {
        ownedIDs.formUnion(ids)
        TeamPersistence.saveOwnedIDs(ownedIDs)
    }

    var ownedCount: Int {
        allCharacters.filter { ownedIDs.contains($0.id) }.count
    }

    func character(id: String?) -> DBLCharacter? {
        guard let id, !id.isEmpty else { return nil }
        return allCharacters.first { $0.id == id }
    }

    var activeTeam: SavedTeam? {
        if let activeTeamID, let team = teams.first(where: { $0.id == activeTeamID }) { return team }
        return teams.first
    }

    /// Personnages de l'équipe active, dans l'ordre des slots (nil = slot vide).
    func members(of team: SavedTeam) -> [DBLCharacter?] {
        team.slots.map { character(id: $0) }
    }

    // MARK: Équipes

    @discardableResult
    func createTeam(name: String? = nil) -> SavedTeam {
        let team = SavedTeam(name: name ?? "Équipe \(teams.count + 1)")
        teams.append(team)
        persistTeams()
        activeTeamID = team.id
        return team
    }

    func updateTeam(_ team: SavedTeam) {
        guard let index = teams.firstIndex(where: { $0.id == team.id }) else { return }
        var copy = team
        copy.memberIds = SavedTeam.normalized(copy.memberIds)
        copy.slotEquips = SavedTeam.normalizedEquips(copy.slotEquips)
        copy.updatedAt = Date()
        // Le Leader est le personnage du slot 1.
        copy.leaderId = copy.slots[0]
        teams[index] = copy
        persistTeams()
    }

    func renameActiveTeam(to name: String) {
        guard var team = activeTeam else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        team.name = trimmed
        updateTeam(team)
    }

    func deleteTeam(id: UUID) {
        teams.removeAll { $0.id == id }
        if teams.isEmpty {
            teams = [SavedTeam(name: "Équipe 1")]
        }
        if activeTeamID == id || activeTeamID == nil || !teams.contains(where: { $0.id == activeTeamID }) {
            activeTeamID = teams.first?.id
        }
        persistTeams()
    }

    func selectTeam(named name: String) -> Bool {
        let needle = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let team = teams.first(where: { $0.name.lowercased() == needle }) else { return false }
        activeTeamID = team.id
        return true
    }

    /// Place un personnage dans un slot de l'équipe active. Si le personnage est déjà
    /// présent dans un autre slot, les deux slots sont échangés.
    func setMember(_ characterID: String?, at slot: Int) {
        guard var team = activeTeam, (0..<SavedTeam.slotCount).contains(slot) else { return }
        var ids = SavedTeam.normalized(team.memberIds)
        var equips = SavedTeam.normalizedEquips(team.slotEquips)
        if let characterID, !characterID.isEmpty, let existing = ids.firstIndex(of: characterID), existing != slot {
            ids.swapAt(existing, slot)
            equips.swapAt(existing, slot)
        } else {
            if ids[slot] != (characterID ?? "") {
                equips[slot] = Array(repeating: "", count: SavedTeam.equipSlotCount)
            }
            ids[slot] = characterID ?? ""
        }
        team.memberIds = ids
        team.slotEquips = equips
        updateTeam(team)
    }

    func removeMember(at slot: Int) {
        setMember(nil, at: slot)
    }

    /// Définit le personnage du slot donné comme Leader (échange avec le slot 1).
    func makeLeader(slot: Int) {
        guard var team = activeTeam, (0..<SavedTeam.slotCount).contains(slot), slot != 0 else { return }
        var ids = SavedTeam.normalized(team.memberIds)
        var equips = SavedTeam.normalizedEquips(team.slotEquips)
        ids.swapAt(0, slot)
        equips.swapAt(0, slot)
        team.memberIds = ids
        team.slotEquips = equips
        updateTeam(team)
    }

    func clearActiveTeam() {
        guard var team = activeTeam else { return }
        team.memberIds = SavedTeam.normalized([])
        team.slotEquips = SavedTeam.normalizedEquips([])
        updateTeam(team)
    }

    func applyAutoBuild(_ result: AutoBuildResult) {
        guard var team = activeTeam else { return }
        team.memberIds = SavedTeam.normalized(result.memberIds)
        team.slotEquips = SavedTeam.normalizedEquips(result.slotEquips)
        updateTeam(team)
    }

    func applySlotEquips(_ slotEquips: [[String]]) {
        guard var team = activeTeam else { return }
        team.slotEquips = SavedTeam.normalizedEquips(slotEquips)
        updateTeam(team)
    }

    func setEquip(_ equipID: String?, at slot: Int, equipIndex: Int) {
        guard var team = activeTeam,
              (0..<SavedTeam.slotCount).contains(slot),
              (0..<SavedTeam.equipSlotCount).contains(equipIndex) else { return }
        var equips = SavedTeam.normalizedEquips(team.slotEquips)
        let newID = equipID ?? ""
        if !newID.isEmpty, let existing = equips[slot].firstIndex(of: newID), existing != equipIndex {
            equips[slot][existing] = equips[slot][equipIndex]
        }
        equips[slot][equipIndex] = newID
        team.slotEquips = equips
        updateTeam(team)
    }

    func equippedIDs(slot: Int) -> [String] {
        guard let team = activeTeam else { return Array(repeating: "", count: SavedTeam.equipSlotCount) }
        return team.equips(at: slot)
    }

    private func persistTeams() {
        TeamPersistence.saveTeams(teams)
    }

    // MARK: Personnages personnalisés

    func addCustomCharacter(_ character: DBLCharacter) {
        var c = character
        c.isCustom = true
        if let index = customCharacters.firstIndex(where: { $0.id == c.id }) {
            customCharacters[index] = c
        } else {
            customCharacters.append(c)
        }
        TeamPersistence.saveCustomCharacters(customCharacters)
    }

    /// Supprime un personnage personnalisé et le retire de toutes les équipes.
    func deleteCustomCharacter(id: String) {
        guard customCharacters.contains(where: { $0.id == id }) else { return }
        customCharacters.removeAll { $0.id == id }
        TeamPersistence.saveCustomCharacters(customCharacters)
        for i in teams.indices {
            var ids = SavedTeam.normalized(teams[i].memberIds)
            var changed = false
            for s in ids.indices where ids[s] == id {
                ids[s] = ""
                changed = true
            }
            if changed {
                teams[i].memberIds = ids
                teams[i].leaderId = teams[i].slots.first ?? nil
                teams[i].updatedAt = Date()
            }
        }
        persistTeams()
    }

    /// Tous les tags présents dans le roster (pour les filtres).
    var availableTags: [String] {
        var set = Set<String>()
        for c in allCharacters { for t in c.tags { set.insert(t) } }
        return set.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}
