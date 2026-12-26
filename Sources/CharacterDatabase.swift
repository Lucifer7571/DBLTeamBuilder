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
    private static func z(_ tags: [String], sa: Double = 0, ba: Double = 0, sd: Double = 0, bd: Double = 0, hp: Double = 0, cr: Double = 0, elements: [ElementType] = []) -> ZAbility {
        ZAbility(targetTags: tags, buffs: StatBuff(strikeAttack: sa, blastAttack: ba, strikeDefense: sd, blastDefense: bd, maxHealth: hp, critical: cr), targetElements: elements.isEmpty ? nil : elements)
    }

    private static func zk(_ element: ElementType, _ tag: String, sa: Double = 0, ba: Double = 0, sd: Double = 0, bd: Double = 0, hp: Double = 0, cr: Double = 0, rarity: Rarity? = nil) -> ZenkaiAbility {
        ZenkaiAbility(targetElement: element, targetTag: tag, buffs: StatBuff(strikeAttack: sa, blastAttack: ba, strikeDefense: sd, blastDefense: bd, maxHealth: hp, critical: cr), targetRarity: rarity)
    }

    private static let strikeEquips = ["Équipement Strike Attack / Strike Defense", "Équipement Critical", "Équipement dégâts Strike"]
    private static let blastEquips = ["Équipement Blast Attack / Blast Defense", "Équipement Critical", "Équipement dégâts Blast"]
    private static let defenseEquips = ["Équipement Max Health", "Équipement Strike & Blast Defense", "Équipement réduction des dégâts"]
    private static let benchEquips = ["Équipement Max Health", "Équipement défensif", "Équipement utilitaire (banc)"]

    /// Roster de départ vérifié sur https://dblegends.net (rareté, couleur, tags,
    /// Capacité Z, Zenkai et portrait HTTP 200). Ajoute tes propres unités via
    /// « Créer un perso personnalisé ».
    static let builtIn: [DBLCharacter] = [
        DBLCharacter(id: "net-2", code: "DBL01-36S", name: "Gohan (Kid) (YEL)",
                     rarity: .sparking, element: .yellow, style: .melee,
                     tags: ["Hybrid Saiyan", "Son Family", "Kids", "Saiyan Saga (Z)", "Gohan"],
                     zAbility: z(["Hybrid Saiyan"], hp: 20),
                     recommendedEquips: [],
                     dblegendsId: 2,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0002_GohanKid_01.webp"),

        DBLCharacter(id: "ex-mai", code: "DBL08-03S", name: "Mai (GRN)",
                     rarity: .sparking, element: .green, style: .support,
                     tags: ["Girls", "Future", "Weapon Wielder", "\"Future\" Trunks Saga (S)", "Mai"],
                     zAbility: z(["Future", "Girls"], hp: 25),
                     recommendedEquips: [],
                     dblegendsId: 51,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0051_MaiFuture_01.webp"),

        DBLCharacter(id: "net-64", code: "DBL03-08E", name: "1st Form Cell (YEL)",
                     rarity: .extreme, element: .yellow, style: .support,
                     tags: ["Android", "Absorption", "Regeneration", "Future", "Powerful Opponent", "DBL03-08E", "Unknown", "Cell Saga (Z)", "Cell"],
                     zAbility: z(["Android"], hp: 18),
                     zenkaiAbility: zk(.yellow, "Android", ba: 30, sd: 30),
                     recommendedEquips: [],
                     dblegendsId: 64,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0064_Cell1st_01.webp"),

        DBLCharacter(id: "net-68", code: "DBL03-07E", name: "Android #18 (GRN)",
                     rarity: .extreme, element: .green, style: .defense,
                     tags: ["Android", "Girls", "Twins", "DBL03-07E", "Androids Saga (Z)", "Android #18"],
                     zAbility: z(["Girls"], hp: 18),
                     zenkaiAbility: zk(.green, "Girls", sd: 30, bd: 30),
                     recommendedEquips: [],
                     dblegendsId: 68,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0068_Android18_02.webp"),

        DBLCharacter(id: "net-90", code: "DBL01-21E", name: "Raditz (BLU)",
                     rarity: .extreme, element: .blue, style: .ranged,
                     tags: ["Frieza Force", "Saiyan", "DBL01-21E", "Saiyan Saga (Z)", "Raditz"],
                     zAbility: z(["Saiyan"], hp: 18),
                     zenkaiAbility: zk(.blue, "", sa: 30, ba: 30, rarity: .extreme),
                     recommendedEquips: [],
                     dblegendsId: 90,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0090_Raditz_02.webp"),

        DBLCharacter(id: "zk-bardock-blu", code: "DBL07-04S", name: "Super Saiyan Bardock (BLU)",
                     rarity: .sparking, element: .blue, style: .melee,
                     tags: ["Saiyan", "Super Saiyan", "Team Bardock", "Anime Original Sagas", "Bardock"],
                     zAbility: z(["Super Saiyan"], sa: 25, sd: 25),
                     zenkaiAbility: zk(.blue, "Saiyan", sa: 40, ba: 40, sd: 35, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 151,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0151_BardockSS1_151.webp"),

        DBLCharacter(id: "zk-ssj2-gohan-red", code: "DBL10-06S", name: "LL Super Saiyan 2 Gohan (Youth) (RED)",
                     rarity: .legendsLimited, element: .red, style: .ranged,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2", "DBL10-06S", "Cell Saga (Z)", "Gohan"],
                     zAbility: z(["Hybrid Saiyan", "Son Family"], ba: 35),
                     zenkaiAbility: zk(.red, "Son Family", sa: 35, ba: 40, sd: 35, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 191,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0191_GohanTeenSS2_191.webp"),

        DBLCharacter(id: "net-199", code: "DBL11-08S", name: "Super Saiyan 3 Gotenks (YEL)",
                     rarity: .sparking, element: .yellow, style: .defense,
                     tags: ["Hybrid Saiyan", "Super Saiyan 3", "Fusion Warrior", "Fusion", "Kids", "Majin Buu Saga (Z)", "Majin Buu Saga", "Gotenks"],
                     zAbility: z(["Fusion Warrior", "Hybrid Saiyan"], hp: 20),
                     zenkaiAbility: zk(.yellow, "Fusion Warrior", sa: 35, ba: 35, sd: 40, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 199,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0199_GotenksSS3_199.webp"),

        DBLCharacter(id: "zk-super-vegito-pur", code: "DBL13-03S", name: "LL Super Vegito (PUR)",
                     rarity: .legendsLimited, element: .purple, style: .melee,
                     tags: ["Saiyan", "Super Saiyan", "Fusion Warrior", "Potara", "DBL13-03S", "Majin Buu Saga (Z)", "Majin Buu Saga", "Vegito"],
                     zAbility: z(["Fusion Warrior"], sa: 30, sd: 30, hp: 12),
                     zenkaiAbility: zk(.purple, "Saiyan", sa: 40, ba: 35, sd: 40, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 224,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0224_VegitoSV_224.webp"),

        DBLCharacter(id: "zk-ssj3-goku-grn", code: "DBL17-05S", name: "LL Super Saiyan 3 Goku (GRN)",
                     rarity: .legendsLimited, element: .green, style: .ranged,
                     tags: ["Saiyan", "Super Saiyan 3", "Son Family", "DBL17-05S", "Majin Buu Saga (Z)", "Majin Buu Saga", "Goku"],
                     zAbility: z(["Saiyan"], sd: 33, bd: 33),
                     zenkaiAbility: zk(.green, "Saiyan", sa: 35, ba: 40, sd: 35, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 251,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0251_GokuSS3_251.webp"),

        DBLCharacter(id: "ll-gogeta-blue", code: "DBL30-01S", name: "LL Super Saiyan God SS Gogeta (YEL)",
                     rarity: .legendsLimited, element: .yellow, style: .melee,
                     tags: ["Saiyan", "Super Saiyan God SS", "Fusion Warrior", "God Ki", "Fusion", "DBL30-01S", "Festival", "Festival 2020", "Sagas From the Movies", "Movies", "Gogeta"],
                     zAbility: z(["Sagas From the Movies", "Movies", "God Ki", "Fusion Warrior"], sa: 35, ba: 35),
                     zenkaiAbility: zk(.yellow, "Sagas From the Movies", sa: 40, ba: 40, sd: 35, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 285,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0285_Gtb_285.webp"),

        DBLCharacter(id: "sp-baby-vegeta", code: "DBL21-02S", name: "Baby Vegeta (GRN)",
                     rarity: .sparking, element: .green, style: .support,
                     tags: ["Merging", "GT", "Transforming Warrior", "Regeneration", "Saiyan", "Powerful Opponent", "DBL21-02S", "Unknown", "Super Baby Saga (GT)", "Baby"],
                     zAbility: z(["GT", "Saiyan"], sa: 32),
                     recommendedEquips: [],
                     dblegendsId: 296,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0296_VegetaBaby_296.webp"),

        DBLCharacter(id: "sp-android-21", code: "DBL-EVT-42S", name: "Android #21 (RED)",
                     rarity: .sparking, element: .red, style: .ranged,
                     tags: ["Android", "Regeneration", "Girls", "Transforming Warrior", "Absorption", "Event Exclusive", "DRAGON BALL FighterZ", "DBL-EVT-42S", "Android #21"],
                     zAbility: z(["Android", "Regeneration"], ba: 28, bd: 28),
                     zenkaiAbility: zk(.red, "Android", sa: 20, ba: 25, sd: 25, bd: 20),
                     recommendedEquips: [],
                     dblegendsId: 299,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0299_Android21_299.webp"),

        DBLCharacter(id: "net-318", code: "DBL24-01S", name: "LL Super Saiyan God SS Vegito (BLU)",
                     rarity: .legendsLimited, element: .blue, style: .melee,
                     tags: ["Saiyan", "Super Saiyan God SS", "God Ki", "Future", "Fusion Warrior", "Potara", "DBL24-01S", "\"Future\" Trunks Saga (S)", "Vegito"],
                     zAbility: z(["Fusion Warrior", "God Ki", "Future"], sa: 38, sd: 38),
                     zenkaiAbility: zk(.blue, "God Ki", sa: 40, ba: 40, sd: 35, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 318,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0318_VegitoSSGSS_318.webp"),

        DBLCharacter(id: "zk-zamasu-pur", code: "DBL24-08S", name: "Fusion Zamasu (PUR)",
                     rarity: .sparking, element: .purple, style: .ranged,
                     tags: ["God Ki", "Future", "Regeneration", "Fusion Warrior", "Potara", "Powerful Opponent", "DBL24-08S", "\"Future\" Trunks Saga (S)", "Zamasu"],
                     zAbility: z(["Future", "God Ki"], ba: 32, bd: 32),
                     zenkaiAbility: zk(.purple, "God Ki", sa: 40, ba: 40, sd: 35, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 320,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0320_ZamasM_320.webp"),

        DBLCharacter(id: "sp-hit", code: "DBL33-04S", name: "Hit (PUR)",
                     rarity: .sparking, element: .purple, style: .melee,
                     tags: ["Universe 6", "Rival Universe", "DBL33-04S", "\"Future\" Trunks Saga (S)", "Hit"],
                     zAbility: z(["Rival Universe"], sa: 38, ba: 38, elements: [.purple, .red]),
                     recommendedEquips: [],
                     dblegendsId: 337,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0337_Hit_337.webp"),

        DBLCharacter(id: "ll-future-gohan", code: "DBL31-01S", name: "LL Super Saiyan Gohan (YEL)",
                     rarity: .legendsLimited, element: .yellow, style: .melee,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan", "Future", "DBL31-01S", "Androids Saga (Z)", "Gohan"],
                     zAbility: z(["Future", "Hybrid Saiyan"], sa: 37, sd: 37),
                     zenkaiAbility: zk(.yellow, "Future", sa: 40, ba: 35, sd: 40, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 375,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0375_GohanFSS1_375.webp"),

        DBLCharacter(id: "ll-ssj4-goku", code: "DBL34-01S", name: "LL Super Saiyan 4 Goku (YEL)",
                     rarity: .legendsLimited, element: .yellow, style: .melee,
                     tags: ["Saiyan", "Son Family", "GT", "Super Saiyan 4", "DBL34-01S", "Shadow Dragon Saga (GT)", "Goku"],
                     zAbility: z(["GT", "Son Family"], sa: 37, sd: 37),
                     zenkaiAbility: zk(.yellow, "Saiyan", sa: 40, ba: 35, sd: 40, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 388,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0388_GokuSS4_388.webp"),

        DBLCharacter(id: "net-392", code: "DBL35-01S", name: "LL Super Saiyan 4 Gogeta (GRN)",
                     rarity: .legendsLimited, element: .green, style: .defense,
                     tags: ["Saiyan", "Super Saiyan 4", "Fusion Warrior", "GT", "Fusion", "DBL35-01S", "Shadow Dragon Saga (GT)", "Gogeta"],
                     zAbility: z(["GT", "Fusion Warrior", "Saiyan"], sd: 35, bd: 35),
                     zenkaiAbility: zk(.green, "Fusion Warrior", sa: 35, ba: 35, sd: 40, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 392,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0392_GogetaSS4_392.webp"),

        DBLCharacter(id: "sp-ssj-trunks-future", code: "DBL41-02S", name: "LL Super Saiyan Trunks (Adult) (BLU)",
                     rarity: .legendsLimited, element: .blue, style: .melee,
                     tags: ["Hybrid Saiyan", "Super Saiyan", "Future", "Vegeta Clan", "Vegeta Family", "Weapon Wielder", "DBL41-02S", "Festival", "Festival 2021", "\"Future\" Trunks Saga (S)", "Trunks"],
                     zAbility: z(["Vegeta Clan", "Vegeta Family", "Future", "Hybrid Saiyan"], sa: 35, sd: 35),
                     zenkaiAbility: zk(.blue, "Vegeta Clan", sa: 40, ba: 35, sd: 35, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 451,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0451_TrunksFutureSS1_451.webp"),

        DBLCharacter(id: "ll-jiren", code: "DBL44-01S", name: "LL Jiren: Full Power (PUR)",
                     rarity: .legendsLimited, element: .purple, style: .ranged,
                     tags: ["Rival Universe", "Universe 11", "Powerful Opponent", "Universe Rep", "DBL44-01S", "Universe Survival Saga (S)", "Jiren"],
                     zAbility: z(["Universe Survival Saga (S)", "Rival Universe", "Powerful Opponent"], ba: 38, bd: 38),
                     zenkaiAbility: zk(.purple, "Powerful Opponent", sa: 35, ba: 40, sd: 35, bd: 40),
                     recommendedEquips: [],
                     dblegendsId: 462,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0462_JirenFP_462.webp"),

        DBLCharacter(id: "ll-ui-goku", code: "DBL47-01S", name: "LL Ultra Instinct Goku (RED)",
                     rarity: .legendsLimited, element: .red, style: .melee,
                     tags: ["Saiyan", "Son Family", "God Ki", "Universe Rep", "DBL47-01S", "Universe Survival Saga (S)", "Goku"],
                     zAbility: z(["God Ki", "Universe Survival Saga (S)", "Saiyan"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 477,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0477_GokuUI_477.webp"),

        DBLCharacter(id: "ul-super-vegito", code: "DBL49-01U", name: "ULTRA Super Vegito (YEL)",
                     rarity: .ultra, element: .yellow, style: .defense,
                     tags: ["Saiyan", "Super Saiyan", "Fusion Warrior", "Potara", "DBL49-01U", "Majin Buu Saga (Z)", "Majin Buu Saga", "Vegito"],
                     zAbility: z(["Fusion Warrior", "Saiyan"], sd: 42, bd: 42),
                     ultraAbilityTag: "Fusion Warrior",
                     recommendedEquips: [],
                     dblegendsId: 487,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0487_VegitoSV_487.webp"),

        DBLCharacter(id: "net-491", code: "DBL52-01S", name: "LL Beast Gohan (BLU)",
                     rarity: .legendsLimited, element: .blue, style: .melee,
                     tags: ["Hybrid Saiyan", "Son Family", "Sagas From the Movies (SUPER HERO)", "Movies", "Sagas From the Movies", "Gohan"],
                     zAbility: z(["Hybrid Saiyan", "Sagas From the Movies", "Movies", "Son Family"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 491,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0491_GohanSHB_491.webp"),

        DBLCharacter(id: "net-495", code: "DBL51-03U", name: "ULTRA Legendary Super Saiyan Broly (PUR)",
                     rarity: .ultra, element: .purple, style: .melee,
                     tags: ["Saiyan", "Super Saiyan", "Powerful Opponent", "DBL51-03U", "Sagas From the Movies", "Movies", "Broly"],
                     zAbility: z(["Sagas From the Movies", "Movies", "Powerful Opponent"], sd: 42, bd: 42),
                     ultraAbilityTag: "Sagas From the Movies",
                     recommendedEquips: [],
                     dblegendsId: 495,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0495_BrolySS1_495.webp"),

        DBLCharacter(id: "net-538", code: "DBL58-03U", name: "ULTRA Buu: Kid (YEL)",
                     rarity: .ultra, element: .yellow, style: .defense,
                     tags: ["Absorption", "Regeneration", "Powerful Opponent", "DBL58-03U", "Unknown", "Majin Buu Saga (Z)", "Majin Buu Saga", "Majin Buu"],
                     zAbility: z(["Regeneration", "Powerful Opponent"], sa: 42, sd: 42),
                     ultraAbilityTag: "Regeneration",
                     recommendedEquips: [],
                     dblegendsId: 538,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0538_BuuFinal_538.webp"),

        DBLCharacter(id: "ul-vegito-blue", code: "DBL61-01U", name: "ULTRA Super Saiyan God SS Vegito (RED)",
                     rarity: .ultra, element: .red, style: .melee,
                     tags: ["Saiyan", "Super Saiyan God SS", "God Ki", "Future", "Fusion Warrior", "Potara", "DBL61-01U", "\"Future\" Trunks Saga (S)", "Vegito"],
                     zAbility: z(["Fusion Warrior", "Future"], sa: 42, sd: 42),
                     ultraAbilityTag: "Fusion Warrior",
                     recommendedEquips: [],
                     dblegendsId: 554,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0554_VegitoSSGSS_554.webp"),

        DBLCharacter(id: "zk-gotenks-yel", code: "DBL65-03S", name: "Gotenks (YEL)",
                     rarity: .sparking, element: .yellow, style: .defense,
                     tags: ["Hybrid Saiyan", "Fusion Warrior", "Fusion", "Sagas From the Movies (SUPER HERO)", "Movies", "Festival", "Festival 2023", "Sagas From the Movies", "Gotenks"],
                     zAbility: z(["Sagas From the Movies", "Movies", "Hybrid Saiyan", "Fusion Warrior"], sd: 35, bd: 35),
                     recommendedEquips: [],
                     dblegendsId: 580,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0580_GotenksSH_580.webp"),

        DBLCharacter(id: "ul-ui-sign-goku", code: "DBL66-04U", name: "ULTRA Ultra Instinct -Sign- Goku (YEL)",
                     rarity: .ultra, element: .yellow, style: .ranged,
                     tags: ["Saiyan", "Son Family", "God Ki", "Universe Rep", "DBL66-04U", "Festival", "Festival 2023", "Universe Survival Saga (S)", "Goku"],
                     zAbility: z(["Universe Rep", "Saiyan"], ba: 42, bd: 42),
                     ultraAbilityTag: "Universe Rep",
                     recommendedEquips: [],
                     dblegendsId: 586,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0586_GokuUIS_586.webp"),

        DBLCharacter(id: "ll-android-17", code: "DBL67-05S", name: "LL Super #17 (RED)",
                     rarity: .legendsLimited, element: .red, style: .ranged,
                     tags: ["Android", "Merging", "Fusion Warrior", "GT", "Powerful Opponent", "DBL67-05S", "Super #17 Saga (GT)", "Android #17"],
                     zAbility: z(["GT", "Android", "Powerful Opponent"], ba: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 595,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0595_Super17_595.webp"),

        DBLCharacter(id: "ul-ssj2-gohan", code: "DBL68-03U", name: "ULTRA Super Saiyan 2 Gohan (Youth) (GRN)",
                     rarity: .ultra, element: .green, style: .ranged,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2", "DBL68-03U", "Cell Saga (Z)", "Gohan"],
                     zAbility: z(["Hybrid Saiyan", "Son Family"], sd: 42, bd: 42),
                     ultraAbilityTag: "Hybrid Saiyan",
                     recommendedEquips: [],
                     dblegendsId: 599,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0599_GohanTeenSS2_599.webp"),

        DBLCharacter(id: "ul-golden-frieza", code: "DBL69-03U", name: "ULTRA Golden Frieza (PUR)",
                     rarity: .ultra, element: .purple, style: .melee,
                     tags: ["Frieza Force", "Transforming Warrior", "Lineage of Evil", "Powerful Opponent", "DBL69-03U", "Sagas From the Movies", "Movies", "Frieza"],
                     zAbility: z(["Powerful Opponent", "Sagas From the Movies", "Movies"], sa: 42, sd: 42),
                     ultraAbilityTag: "Powerful Opponent",
                     recommendedEquips: [],
                     dblegendsId: 603,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0603_FriezaGold_603.webp"),

        DBLCharacter(id: "ul-ssj4-gogeta", code: "DBL73-01U", name: "ULTRA Super Saiyan 4 Gogeta (PUR)",
                     rarity: .ultra, element: .purple, style: .melee,
                     tags: ["Saiyan", "Super Saiyan 4", "Fusion Warrior", "GT", "Fusion", "Shadow Dragon Saga (GT)", "Gogeta"],
                     zAbility: z(["Fusion Warrior", "GT"], sa: 42, ba: 42),
                     ultraAbilityTag: "Fusion Warrior",
                     recommendedEquips: [],
                     dblegendsId: 621,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0621_GogetaSS4_621.webp"),

        DBLCharacter(id: "ll-fused-zamasu", code: "DBL79-04S", name: "LL Fusion Zamasu (RED)",
                     rarity: .legendsLimited, element: .red, style: .melee,
                     tags: ["God Ki", "Future", "Regeneration", "Fusion Warrior", "Potara", "Powerful Opponent", "DBL79-04S", "\"Future\" Trunks Saga (S)", "Zamasu"],
                     zAbility: z(["Future", "Powerful Opponent", "God Ki"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 661,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0661_ZamasM_661.webp"),

        DBLCharacter(id: "net-684", code: "DBL96-01L", name: "LR Super Saiyan God Shallet (GRN)",
                     rarity: .legend, element: .green, style: .ranged,
                     tags: ["Saiyan", "Super Saiyan God", "Fusion Warrior", "God Ki", "Fusion", "Game Originals", "Shallet"],
                     zAbility: z(["Game Originals", "Fusion Warrior", "God Ki"], ba: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 684,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0684_ShalletSSG_684.webp"),

        DBLCharacter(id: "ll-ssj2-gohan-youth", code: "DBL90-02S", name: "LL Super Saiyan 2 Gohan (Youth) (BLU)",
                     rarity: .legendsLimited, element: .blue, style: .melee,
                     tags: ["Hybrid Saiyan", "Son Family", "Super Saiyan 2", "Festival", "Festival 2025", "Cell Saga (Z)", "Gohan"],
                     zAbility: z(["Son Family", "Hybrid Saiyan", "Cell Saga (Z)"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 710,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0710_GohanTeenSS2_710.webp"),

        DBLCharacter(id: "lr-super-vegito", code: "DBL92-01L", name: "LR Super Vegito (PUR)",
                     rarity: .legend, element: .purple, style: .melee,
                     tags: ["Saiyan", "Super Saiyan", "Fusion Warrior", "Potara", "Majin Buu Saga (Z)", "Majin Buu Saga", "Vegito"],
                     zAbility: z(["Fusion Warrior", "Saiyan", "Majin Buu Saga (Z)"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 717,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0717_VegitoSV_717.webp"),

        DBLCharacter(id: "lr-piccolo-kami", code: "DBL92-03L", name: "LR Fused with Kami Piccolo (BLU)",
                     rarity: .legend, element: .blue, style: .ranged,
                     tags: ["Regeneration", "Merging", "Super Warrior", "Namekian", "Unknown", "Cell Saga (Z)", "Piccolo"],
                     zAbility: z(["Regeneration", "Super Warrior", "Cell Saga (Z)"], ba: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 719,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0719_Piccolo_719.webp"),

        DBLCharacter(id: "net-722", code: "DBL93-02L", name: "LR Super Saiyan 3 Goku (Mini) (PUR)",
                     rarity: .legend, element: .purple, style: .melee,
                     tags: ["Saiyan", "Son Family", "Super Saiyan 3", "DAIMA", "Kids", "DAIMA Saga", "Goku"],
                     zAbility: z(["DAIMA", "Saiyan", "Son Family"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 722,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0722_GokuKidDMSS3_722.webp"),

        DBLCharacter(id: "net-725", code: "DBL94-01L", name: "LR Bardock (YEL)",
                     rarity: .legend, element: .yellow, style: .defense,
                     tags: ["Saiyan", "Team Bardock", "Anime Original Sagas", "Bardock"],
                     zAbility: z(["Saiyan"], sd: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 725,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0725_Bardock_725.webp"),

        DBLCharacter(id: "lr-goku-black-rose-usv", code: "DBL94-04L", name: "LR Super Saiyan Rosé Ultra Supervillain Goku Black (BLU)",
                     rarity: .legend, element: .blue, style: .melee,
                     tags: ["Saiyan", "Future", "God Ki", "Super Saiyan Rosé", "Powerful Opponent", "Weapon Wielder", "DRAGON BALL XENOVERSE 2", "Goku Black"],
                     zAbility: z(["God Ki", "Future", "Powerful Opponent"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 726,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0726_GokuBlackXV2_726.webp"),

        DBLCharacter(id: "lr-broly-fury", code: "DBL95-02L", name: "LR Broly: Fury (GRN)",
                     rarity: .legend, element: .green, style: .defense,
                     tags: ["Saiyan", "Frieza Force", "Powerful Opponent", "Sagas From the Movies", "Movies", "Broly"],
                     zAbility: z(["Sagas From the Movies", "Movies", "Powerful Opponent", "Saiyan"], sd: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 730,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0730_BrolyB_730.webp"),

        DBLCharacter(id: "net-733", code: "DBL96-02L", name: "LR Super Saiyan Trunks (Teen) & Gohan (RED)",
                     rarity: .legend, element: .red, style: .ranged,
                     tags: ["Hybrid Saiyan", "Vegeta Clan", "Vegeta Family", "Future", "Super Saiyan", "Weapon Wielder", "Son Family", "Game Originals", "Trunks"],
                     zAbility: z(["Hybrid Saiyan", "Future", "Game Originals"], ba: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 733,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0733_TrunksSS1_733.webp"),

        DBLCharacter(id: "net-737", code: "DBL97-02L", name: "LR Android #17 & Golden Frieza (BLU)",
                     rarity: .legend, element: .blue, style: .support,
                     tags: ["Android", "Twins", "Universe Rep", "Frieza Force", "Transforming Warrior", "Lineage of Evil", "Otherworld Warrior", "Universe Survival Saga (S)", "Android #17"],
                     zAbility: z(["Universe Rep", "Android", "Lineage of Evil"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 737,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0737_Android17_737.webp"),

        DBLCharacter(id: "lr-ssgss-kaioken-goku", code: "DBL98-01L", name: "LR Super Saiyan God SS Kaioken Goku (PUR)",
                     rarity: .legend, element: .purple, style: .melee,
                     tags: ["Saiyan", "Son Family", "God Ki", "Super Saiyan God SS", "Universe Rep", "Universe Survival Saga (S)", "Goku"],
                     zAbility: z(["Universe Rep", "God Ki", "Saiyan"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 738,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0738_GokuSSGSSKAIOU_738.webp"),

        DBLCharacter(id: "lr-goku-birdku", code: "DBL99-01L", name: "LR Goku (BLU)",
                     rarity: .legend, element: .blue, style: .melee,
                     tags: ["Saiyan", "Son Family", "Sagas From the Movies", "Movies", "Goku"],
                     zAbility: z(["Sagas From the Movies", "Movies", "Son Family", "Saiyan"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 742,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0742_Goku_742.webp"),

        DBLCharacter(id: "net-745", code: "DBL99-04L", name: "LR 1st Form Frieza: Dodoria & Zarbon (Assist) (RED)",
                     rarity: .legend, element: .red, style: .melee,
                     tags: ["Frieza Force", "Transforming Warrior", "Lineage of Evil", "Powerful Opponent", "Frieza Saga (Z)", "Frieza"],
                     zAbility: z(["Lineage of Evil", "Powerful Opponent", "Frieza Force"], sa: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 745,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0745_Frieza1stPod_745.webp"),

        DBLCharacter(id: "net-748", code: "DBL100-01L", name: "LR Super Saiyan God SS Vegeta (YEL)",
                     rarity: .legend, element: .yellow, style: .ranged,
                     tags: ["Saiyan", "Vegeta Clan", "Vegeta Family", "God Ki", "Super Saiyan God SS", "Future", "\"Future\" Trunks Saga (S)", "Vegeta"],
                     zAbility: z(["Vegeta Clan", "Vegeta Family", "Saiyan", "Future"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 748,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0748_VegetaSSGSS_748.webp"),

        DBLCharacter(id: "net-749", code: "DBL100-02L", name: "LR Omega Shenron (GRN)",
                     rarity: .legend, element: .green, style: .ranged,
                     tags: ["Shadow Dragon", "GT", "Regeneration", "Absorption", "Fusion Warrior", "Powerful Opponent", "Unknown", "Shadow Dragon Saga (GT)", "Syn Shenron"],
                     zAbility: z(["GT", "Powerful Opponent", "Regeneration"], sa: 38, ba: 38),
                     recommendedEquips: [],
                     dblegendsId: 749,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0749_ShenronS1_749.webp"),

        DBLCharacter(id: "net-751", code: "DBL101-01L", name: "LR Super Saiyan 4 Goku & Vegeta (YEL)",
                     rarity: .legend, element: .yellow, style: .melee,
                     tags: ["Saiyan", "GT", "Super Saiyan 4", "Son Family", "Vegeta Clan", "Vegeta Family", "Fusion Warrior", "Fusion", "Festival", "Festival 2026", "Shadow Dragon Saga (GT)", "Goku"],
                     zAbility: z(["GT", "Fusion Warrior", "Saiyan"], sa: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 751,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0751_GokuSS4_751.webp"),

        DBLCharacter(id: "net-753", code: "DBL102-01L", name: "LR Super Saiyan 2 Goku (GRN)",
                     rarity: .legend, element: .green, style: .melee,
                     tags: ["Saiyan", "Super Saiyan 2", "Son Family", "Otherworld Warrior", "Festival", "Festival 2026", "Majin Buu Saga (Z)", "Majin Buu Saga", "Goku"],
                     zAbility: z(["Saiyan", "Son Family", "Majin Buu Saga (Z)"], sa: 38, sd: 38),
                     recommendedEquips: [],
                     dblegendsId: 753,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0753_GokuSS2_753.webp"),

        DBLCharacter(id: "net-754", code: "DBL102-02L", name: "LR Majin Vegeta (RED)",
                     rarity: .legend, element: .red, style: .melee,
                     tags: ["Saiyan", "Super Saiyan 2", "Vegeta Clan", "Vegeta Family", "Festival", "Festival 2026", "Majin Buu Saga (Z)", "Majin Buu Saga", "Vegeta"],
                     zAbility: z(["Saiyan", "Vegeta Clan", "Vegeta Family", "Majin Buu Saga (Z)"], sa: 38, bd: 38),
                     recommendedEquips: [],
                     dblegendsId: 754,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_0754_VegetaM_754.webp"),

        DBLCharacter(id: "sp-shallot", code: "DBL00-01", name: "Shallot (LGT)",
                     rarity: .sparking, element: .light, style: .melee,
                     tags: ["Saiyan", "Game Originals", "Shallot"],
                     zAbility: z(["Saiyan", "Game Originals"], hp: 20),
                     recommendedEquips: [],
                     dblegendsId: 19800,
                     imageURL: "https://dblegends.net/assets/card_icons/BChaIco_9800_Shallot_01.webp"),

    ]

    /// Équipe d'exemple créée au premier lancement.
    static let sampleTeamSlots: [String] = [
        "ul-ssj4-gogeta", "lr-super-vegito", "ll-gogeta-blue",
        "net-199", "zk-super-vegito-pur", "sp-shallot"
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
