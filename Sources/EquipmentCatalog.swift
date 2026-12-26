import Foundation
import SwiftUI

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
        case .unique: return 48
        case .platinum: return 36
        case .awakened: return 28
        case .gold: return 16
        case .other: return 8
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

    var tint: Color {
        switch self {
        case .unique: return Color(red: 0.95, green: 0.35, blue: 0.45)
        case .awakened: return Color(red: 0.98, green: 0.72, blue: 0.22)
        case .platinum: return Color(red: 0.72, green: 0.82, blue: 0.95)
        case .gold: return Color(red: 0.90, green: 0.74, blue: 0.28)
        case .other: return Color.white.opacity(0.45)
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
    /// Groupes réels dblegends.net : OU entre groupes, ET à l'intérieur d'un groupe.
    var conditionGroups: [[String]]
    var source: String
    var imageURL: String?

    var conditionSummary: String {
        var parts: [String] = []
        if !requiredCharacterIDs.isEmpty { parts.append("personnage dédié") }
        if !requiredRarities.isEmpty { parts.append(requiredRarities.map(\.shortName).joined(separator: "/")) }
        if !requiredElements.isEmpty { parts.append(requiredElements.map(\.shortName).joined(separator: "/")) }
        if !requiredTags.isEmpty { parts.append(requiredTags.joined(separator: " + ")) }
        if !requiredStyles.isEmpty { parts.append(requiredStyles.map(\.displayName).joined(separator: "/")) }
        if !conditionGroups.isEmpty {
            parts.append(conditionGroups.map { $0.joined(separator: " + ") }.joined(separator: " ou "))
        }
        return parts.isEmpty ? "Tous les personnages" : parts.joined(separator: " · ")
    }
}

// MARK: - Catalogue intégré (hors ligne)

enum EquipmentCatalog {

    static let builtIn: [AssignableEquip] = [
        eq("neteq-1520", "There's no way that WE...Could lose to someone like you!", .unique, .mixed, groups: [], icon: 1520),
        eq("neteq-1523", "Thanks for 2 years!!", .unique, .mixed, groups: [], icon: 1523),
        eq("neteq-1707", "I wanna see teamwork!", .unique, .mixed, groups: [], icon: 1707),
        eq("neteq-1914", "Hello? Are you napping?", .unique, .mixed, groups: [["Saiyan"], ["Fusion Warrior"], ["GT"]], icon: 1914),
        eq("neteq-2012", "Why don't you pipe down and get busy!", .unique, .mixed, groups: [["GT"], ["Saiyan"]], icon: 2012),
        eq("neteq-1458", "It's impossible, I tell you. Impossible.", .unique, .mixed, groups: [["Saiyan"]], icon: 1458),
        eq("neteq-1871", "Kakarot...", .unique, .mixed, groups: [["Saiyan"]], icon: 1871),
        eq("neteq-2038", "Even if I have to do it with my own two hands...!", .unique, .mixed, groups: [["Saiyan"]], icon: 2038),
        eq("neteq-2043", "Raining Onslaught", .unique, .mixed, groups: [["Fusion Warrior"], ["Powerful Opponent"]], icon: 2043),
        eq("neteq-1209", "Gohaaaaaan!", .unique, .mixed, groups: [["Son Family"], ["Vegeta Clan"], ["Android"]], icon: 1209),
        eq("neteq-1175", "Judgment", .unique, .mixed, groups: [["Fusion Warrior"], ["Sagas From the Movies"]], icon: 1175),
        eq("neteq-1852", "Hmph!!", .unique, .mixed, groups: [["Sagas From the Movies"], ["Fusion Warrior"]], icon: 1852),
        eq("neteq-1745", "Wrooooahhh!!!", .unique, .mixed, groups: [["GT"], ["Powerful Opponent"], ["Android"]], icon: 1745),
        eq("neteq-1940", "Quite the color, huh?", .unique, .mixed, groups: [["Future"], ["Powerful Opponent"]], icon: 1940),
        eq("neteq-2080", "You will know the power of the gods!", .unique, .mixed, groups: [["Future"], ["Powerful Opponent"], ["DRAGON BALL XENOVERSE 2"]], icon: 2080),
        eq("neteq-2074", "Take your time, you're getting sloppy.", .unique, .mixed, groups: [["Son Family"], ["Vegeta Clan"]], icon: 2074),
        eq("neteq-2114", "*Smirk*", .unique, .mixed, groups: [["GT"], ["Fusion Warrior"]], icon: 2114),
        eq("neteq-1325", "Too Bad, #16", .unique, .mixed, groups: [["Powerful Opponent"], ["Cell Saga (Z)"]], icon: 1325),
        eq("neteq-1898", "Ka...me...ha...me...", .unique, .mixed, groups: [["Sagas From the Movies"], ["God Ki"]], icon: 1898),
        eq("neteq-1909", "It's a level of strength I can't reach on my own.", .unique, .mixed, groups: [["Sagas From the Movies"], ["God Ki"]], icon: 1909),
        eq("neteq-1918", "Is the reality of your fate setting in?", .unique, .mixed, groups: [["Powerful Opponent"], ["GT"]], icon: 1918),
        eq("neteq-1923", "If you haven't figured it out yet, you can't win.", .unique, .mixed, groups: [["Powerful Opponent"], ["Sagas From the Movies"]], icon: 1923),
        eq("neteq-1927", "Heh-heh! You're not so tough, Majin Buu!", .unique, .mixed, groups: [["Majin Buu Saga (Z)"], ["Hybrid Saiyan"]], icon: 1927),
        eq("neteq-1447", "Give up, Buu.", .unique, .mixed, groups: [["Fusion Warrior"]], icon: 1447),
        eq("neteq-1528", "Be perfect in hell!", .unique, .mixed, groups: [["Fusion Warrior"]], icon: 1528),
        eq("neteq-1858", "Unleash your true power!", .unique, .mixed, groups: [["Son Family"]], icon: 1858),
        eq("neteq-1864", "Ultimate Gohan Awakens", .unique, .mixed, groups: [["Son Family"]], icon: 1864),
        eq("neteq-2079", "I'll surpass you as I am, with my OWN power!", .unique, .mixed, groups: [["Vegeta Clan"], ["God Ki"], ["DRAGON BALL XENOVERSE 2"]], icon: 2079),
        eq("neteq-1408", "Super Saiyan Goten", .unique, .mixed, groups: [["Super Saiyan"], ["Sagas From the Movies"]], icon: 1408),
        eq("neteq-1882", "Was that too much? I'm still getting used to this...", .unique, .mixed, groups: [["Powerful Opponent"], ["Lineage of Evil"]], icon: 1882),
        eq("neteq-1747", "Uncontrollable Anger", .unique, .mixed, groups: [["Powerful Opponent"]], icon: 1747),
        eq("neteq-1531", "First you'll have to deal with me!", .unique, .mixed, groups: [["Future"]], icon: 1531),
        eq("neteq-1734", "The answer to that is not something you need to know.", .unique, .mixed, groups: [["Future"]], icon: 1734),
        eq("neteq-1735", "The pain will only make me stronger.", .unique, .mixed, groups: [["Future"]], icon: 1735),
        eq("neteq-1771", "Eyes Set on a Fearsome Foe", .unique, .mixed, groups: [["God Ki"]], icon: 1771),
        eq("neteq-1937", "Not if I stop you!", .unique, .mixed, groups: [["Future"]], icon: 1937),
        eq("neteq-1938", "Try not to do anything too crazy.", .unique, .mixed, groups: [["Future"]], icon: 1938),
        eq("neteq-2089", "Not exactly a dignified stand since you're no longer standing.", .unique, .mixed, groups: [["Universe Rep"], ["Android"], ["Lineage of Evil"]], icon: 2089),
        eq("neteq-1343", "Raaaaah!", .unique, .mixed, groups: [["Hybrid Saiyan"]], icon: 1343),
        eq("neteq-1357", "DAAAD!!", .unique, .mixed, groups: [["Hybrid Saiyan"]], icon: 1357),
        eq("neteq-1890", "He's laughing...?", .unique, .mixed, groups: [["Vegeta Clan"], ["Frieza Force"]], icon: 1890),
        eq("neteq-1738", "It is my will that this planet and everyone on it be annihilated!!", .unique, .strike, groups: [["Sagas From the Movies"], ["Lineage of Evil"]], icon: 1738),
        eq("neteq-1228", "Regeneration", .unique, .mixed, groups: [["Regeneration"]], icon: 1228),
        eq("neteq-1529", "Raging Hope for the Future", .unique, .mixed, groups: [["\"Future\" Trunks Saga (S)"]], icon: 1529),
        eq("neteq-1533", "Me, the invincible, the almighty and divine", .unique, .mixed, groups: [["\"Future\" Trunks Saga (S)"]], icon: 1533),
        eq("neteq-1679", "I'm not used to making this transformation yet.", .unique, .mixed, groups: [["Majin Buu Saga (Z)"]], icon: 1679),
        eq("neteq-1782", "Is this what you want? Well, is it?", .unique, .mixed, groups: [["Majin Buu Saga (Z)"]], icon: 1782),
        eq("neteq-1906", "Defiant Gohan", .unique, .mixed, groups: [["Majin Buu Saga (Z)"]], icon: 1906),
        eq("neteq-2123", "I just wanted to go back to being the person I was before!", .unique, .special, groups: [["Majin Buu Saga (Z)"]], icon: 2123),
        eq("neteq-1284", "This is fusion!", .unique, .mixed, groups: [["Fusion"]], icon: 1284),
        eq("neteq-1298", "Day of Reckoning", .unique, .health, groups: [["Androids Saga (Z)"], ["Cell Saga (Z)"]], icon: 1298),
        eq("neteq-1507", "I'm Surprised at My Strength", .unique, .mixed, groups: [["GT"]], icon: 1507),
        eq("neteq-1574", "I have the power of nature inside!", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 1574),
        eq("neteq-1633", "For your sake, I hope that wasn't the cavalry!", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 1633),
        eq("neteq-1711", "You call that a punch?", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 1711),
        eq("neteq-1746", "Piccolo!!", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 1746),
        eq("neteq-1872", "Earth's Energy", .unique, .mixed, groups: [["GT"]], icon: 1872),
        eq("neteq-1874", "I'll slow 'em down so you can count them this time!", .unique, .mixed, groups: [["GT"]], icon: 1874),
        eq("neteq-1900", "Put this on your right ear before it's too late! Please!", .unique, .mixed, groups: [["Potara"]], icon: 1900),
        eq("neteq-2015", "I'm talkin' about yours truly—Big Thirteen.", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 2015),
        eq("neteq-2042", "The Monster Descends", .unique, .mixed, groups: [["Sagas From the Movies"]], icon: 2042),
        eq("neteq-1601", "You're finished!", .unique, .mixed, groups: [["Regeneration", "Powerful Opponent"]], icon: 1601),
        eq("neteq-1934", "Not bad yourself...", .unique, .mixed, groups: [["Majin Buu Saga (Z)", "Saiyan"]], icon: 1934),
        eq("neteq-2045", "Absolute Defense in a Single Finger", .unique, .mixed, groups: [["DAIMA"], ["Vegeta Clan"]], icon: 2045),
        eq("neteq-1124", "Huh? Who's that weirdo?", .unique, .mixed, groups: [["Android"]], icon: 1124),
        eq("neteq-1263", "Cell in his Perfect Form.", .unique, .mixed, groups: [["Android"]], icon: 1263),
        eq("neteq-1327", "Nngrhhh!", .unique, .mixed, groups: [["Android"]], icon: 1327),
        eq("neteq-1352", "It's Over For All of You!", .unique, .mixed, groups: [["Cell Saga (Z)"]], icon: 1352),
        eq("neteq-1380", "Ka... me... ha... me...", .unique, .mixed, groups: [["Cell Saga (Z)"]], icon: 1380),
        eq("neteq-1400", "The Time Machine Takes Off", .unique, .mixed, groups: [["Vegeta Clan"]], icon: 1400),
        eq("neteq-1455", "You're the idiot.", .unique, .mixed, groups: [["Fusion Warrior", "YEL"]], icon: 1455),
        eq("neteq-1586", "You won't even be able to lay a finger on me.", .unique, .mixed, groups: [["Universe Survival Saga (S)"]], icon: 1586),
        eq("neteq-1688", "Let's go!!", .unique, .mixed, groups: [["Universe Survival Saga (S)"]], icon: 1688),
        eq("neteq-1690", "The True Manifestation of Golden Frieza", .unique, .mixed, groups: [["Universe Rep"]], icon: 1690),
        eq("neteq-1702", "Undetectable Monsters", .unique, .mixed, groups: [["Android"]], icon: 1702),
        eq("neteq-1750", "Heheh!", .unique, .mixed, groups: [["Shadow Dragon Saga (GT)"]], icon: 1750),
        eq("neteq-1756", "You four keep hitting him hard.", .unique, .mixed, groups: [["Universe Rep"]], icon: 1756),
        eq("neteq-1794", "Yearning for Strength", .unique, .mixed, groups: [["Universe Rep"]], icon: 1794),
        eq("neteq-1801", "Unfazed Smile", .unique, .mixed, groups: [["Son Family", "YEL"]], icon: 1801),
        eq("neteq-1973", "HAAAAaaaa!", .unique, .mixed, groups: [["DAIMA"], ["Weapon Wielder"]], icon: 1973),
        eq("neteq-2004", "I'll hit you with an attack you won't be able to destroy.", .unique, .mixed, groups: [["Universe Survival Saga (S)"]], icon: 2004),
        eq("neteq-2006", "I'm not gonna let you terrorize them!", .unique, .mixed, groups: [["Universe Survival Saga (S)"]], icon: 2006),
        eq("neteq-2033", "You're free to try and stop me.", .unique, .mixed, groups: [["Universe Rep"]], icon: 2033),
        eq("neteq-2099", "Zarbon, why don't you show them?", .unique, .mixed, groups: [["Frieza Force"]], icon: 2099),
        eq("neteq-2105", "That's simple.", .unique, .mixed, groups: [["Vegeta Clan"]], icon: 2105),
        eq("neteq-2106", "The almighty Prince Vegeta!!", .unique, .health, groups: [["Vegeta Clan"]], icon: 2106),
        eq("neteq-1293", "Historic Showdown", .unique, .special, groups: [["Sagas From the Movies", "Saiyan"]], icon: 1293),
        eq("neteq-1457", "I can beat you with just my legs!", .unique, .mixed, groups: [["Fusion Warrior", "Majin Buu Saga (Z)"]], icon: 1457),
        eq("neteq-1569", "A gift from the Earth!", .unique, .mixed, groups: [["Sagas From the Movies", "Saiyan"]], icon: 1569),
        eq("neteq-1725", "And what was that supposed to be, Goku?", .unique, .mixed, groups: [["Powerful Opponent", "PUR"]], icon: 1725),
        eq("neteq-1912", "I am they; we are one! Unfortunately for you, Omega...", .unique, .mixed, groups: [["Fusion Warrior", "PUR"]], icon: 1912),
        eq("neteq-1963", "Glorio, Locked and Loaded", .unique, .mixed, groups: [["Weapon Wielder"]], icon: 1963),
        eq("neteq-1981", "All you are is a bunch of talk.", .unique, .mixed, groups: [["DB"], ["Weapon Wielder"]], icon: 1981),
        eq("neteq-1998", "I'm everlasting!", .unique, .mixed, groups: [["Future", "Powerful Opponent"]], icon: 1998),
        eq("neteq-2061", "Blast from Behind", .unique, .mixed, groups: [["Sagas From the Movies", "Saiyan"]], icon: 2061),
        eq("neteq-2065", "Breaking Through Yet Another Wall", .unique, .health, groups: [["Sagas From the Movies", "Saiyan"]], icon: 2065),
        eq("neteq-1364", "Instant Transmission", .unique, .mixed, groups: [["Powerful Opponent", "RED"]], icon: 1364),
        eq("neteq-1704", "Times ten!!!!", .unique, .mixed, groups: [["God Ki", "YEL"]], icon: 1704),
        eq("neteq-1766", "Saiyan in Red", .unique, .mixed, groups: [["Game Originals"]], icon: 1766),
        eq("neteq-1817", "Your divine power's not looking so \"wondrous\" now!", .unique, .mixed, groups: [["Fusion Warrior", "RED"]], icon: 1817),
        eq("neteq-1842", "What do you mean, \"done\"?", .unique, .mixed, groups: [["Lineage of Evil"]], icon: 1842),
        eq("neteq-1947", "Overwhelming Difference in Power", .unique, .mixed, groups: [["Powerful Opponent", "Sagas From the Movies"]], icon: 1947),
        eq("neteq-1974", "GOOOOOOOOO!!!", .unique, .mixed, groups: [["Son Family", "BLU"]], icon: 1974),
        eq("neteq-1999", "Prepared to Withstand a Tremendous Attack", .unique, .mixed, groups: [["Saiyan", "Universe Rep"]], icon: 1999),
        eq("neteq-2025", "No, Pan, don't worry.", .unique, .mixed, groups: [["Son Family", "GRN"]], icon: 2025),
        eq("neteq-2083", "8th Anniversary Shallet", .unique, .mixed, groups: [["Game Originals"]], icon: 2083),
        eq("neteq-2085", "8th Anniversary Giblet", .unique, .mixed, groups: [["Game Originals"]], icon: 2085),
        eq("neteq-1257", "Obtain your Perfect Form.", .unique, .mixed, groups: [["Vegeta Clan", "RED"]], icon: 1257),
        eq("neteq-1291", "Frenzied Power", .unique, .mixed, groups: [["Sagas From the Movies", "BLU"]], icon: 1291),
        eq("neteq-1561", "Now, Kakarot...", .unique, .mixed, groups: [["Sagas From the Movies", "PUR"]], icon: 1561),
        eq("neteq-1600", "Don't screw with me!", .unique, .mixed, groups: [["Regeneration", "RED"]], icon: 1600),
        eq("neteq-1642", "Okay, that was a neat trick...", .unique, .mixed, groups: [["Sagas From the Movies", "YEL"]], icon: 1642),
        eq("neteq-1649", "No way! You've lived long enough!", .unique, .mixed, groups: [["Anime Original Sagas"]], icon: 1649),
        eq("neteq-1652", "There are those actually capable of producing a satellite!", .unique, .mixed, groups: [["Saiyan Saga (Z)"]], icon: 1652),
        eq("neteq-1659", "This way, buddy", .unique, .mixed, groups: [["Saiyan Saga (Z)"]], icon: 1659),
        eq("neteq-1672", "This proves our transformative power!", .unique, .mixed, groups: [["Zamasu"]], icon: 1672),
        eq("neteq-1703", "The Androids Appear", .unique, .mixed, groups: [["Androids Saga (Z)"]], icon: 1703),
        eq("neteq-1759", "Irrepressible Power", .unique, .mixed, groups: [["God Ki", "PUR"]], icon: 1759),
        eq("neteq-1784", "Haahahaha!", .unique, .mixed, groups: [["Regeneration", "YEL"]], icon: 1784),
        eq("neteq-1808", "An old-fashioned superhero!", .unique, .mixed, groups: [["Sagas From the Movies (SUPER HERO)"]], icon: 1808),
        eq("neteq-1885", "The Z Warriors Assembled", .unique, .health, groups: [["Saiyan Saga (Z)"]], icon: 1885),
        eq("neteq-1888", "Vegeta Takes Nappa's Hand", .unique, .mixed, groups: [["Saiyan Saga (Z)"]], icon: 1888),
        eq("neteq-1930", "Silent Provocation", .unique, .mixed, groups: [["Vegeta Clan", "YEL"]], icon: 1930),
        eq("neteq-1342", "You've Overstepped the Line!", .unique, .mixed, groups: [["Hybrid Saiyan", "GRN"]], icon: 1342),
        eq("neteq-1382", "Believe in yourself, Gohan!", .unique, .mixed, groups: [["Gohan", "DBL10-06S"]], icon: 1382),
        eq("neteq-1393", "Advance Toward Victory", .unique, .mixed, groups: [["Gohan", "DBL10-06S"]], icon: 1393),
        eq("neteq-1443", "This is Super Vegito!", .unique, .special, groups: [["Vegito", "DBL13-03S"]], icon: 1443),
        eq("neteq-1516", "See ya!", .unique, .mixed, groups: [["Goku", "DBL17-05S"]], icon: 1516),
        eq("neteq-1524", "Vegito blue!", .unique, .mixed, groups: [["Vegito", "DBL24-01S"]], icon: 1524),
        eq("neteq-1562", "Then die here, fool!", .unique, .mixed, groups: [["Powerful Opponent", "BLU"]], icon: 1562),
        eq("neteq-1580", "Universe 11", .unique, .mixed, groups: [["Universe 11"]], icon: 1580),
        eq("neteq-1621", "Dragon Fist!", .unique, .mixed, groups: [["Goku", "DBL34-01S"]], icon: 1621),
        eq("neteq-1624", "I have the power to destroy you now!", .unique, .mixed, groups: [["Gogeta", "DBL35-01S"]], icon: 1624),
        eq("neteq-1666", "I thank you.", .unique, .mixed, groups: [["Sagas From the Movies", "GRN"]], icon: 1666),
        eq("neteq-1671", "We won't let you win!", .unique, .mixed, groups: [["Trunks", "DBL41-02S"]], icon: 1671),
        eq("neteq-1680", "Duel on a Vanishing Planet!", .unique, .mixed, groups: [["Frieza Saga (Z)"]], icon: 1680),
        eq("neteq-1683", "It doesn't matter how high you climb; I will not lose.", .unique, .mixed, groups: [["Jiren", "DBL44-01S"]], icon: 1683),
        eq("neteq-1687", "Haaaaa...!!", .unique, .mixed, groups: [["Super Saiyan God SS", "Universe Survival Saga (S)"]], icon: 1687),
        eq("neteq-1724", "The Legendary Super Saiyan", .unique, .mixed, groups: [["Sagas From the Movies", "Super Saiyan"]], icon: 1724),
        eq("neteq-1748", "Because I'm not done improving yet.", .unique, .mixed, groups: [["Universe Rep", "RED"]], icon: 1748),
        eq("neteq-1761", "Fighting Against Despair!!", .unique, .mixed, groups: [["Gohan", "DBL31-01S"]], icon: 1761),
        eq("neteq-1777", "Concentrated Fury", .unique, .mixed, groups: [["Future", "GRN"]], icon: 1777),
        eq("neteq-1841", "You wanted me at my strongest...so here I am...", .unique, .mixed, groups: [["Frieza Saga (Z)"]], icon: 1841),
        eq("neteq-1854", "Merciless Pursuit", .unique, .mixed, groups: [["Regeneration", "BLU"]], icon: 1854),
        eq("neteq-1861", "A New Instinct", .unique, .mixed, groups: [["Universe Rep", "YEL"]], icon: 1861),
        eq("neteq-1880", "I told you not to underestimate us Saiyans!", .unique, .mixed, groups: [["Shallot"]], icon: 1880),
        eq("neteq-1881", "A New Form", .unique, .mixed, groups: [["Lineage of Evil", "PUR"]], icon: 1881),
        eq("neteq-1908", "A God Facing a God", .unique, .mixed, groups: [["God Ki", "Sagas From the Movies"]], icon: 1908),
        eq("neteq-1949", "Miniaturized Goku", .unique, .mixed, groups: [["DAIMA"]], icon: 1949),
        eq("neteq-1961", "Goku Gets It Done!", .unique, .mixed, groups: [["DAIMA"]], icon: 1961),
        eq("neteq-1969", "Vegeta on the Attack", .unique, .mixed, groups: [["DAIMA"]], icon: 1969),
        eq("neteq-1971", "Ready for Battle", .unique, .mixed, groups: [["DAIMA"]], icon: 1971),
        eq("neteq-1975", "Thanks again, Dragon Balls!", .unique, .mixed, groups: [["Goku", "DBL17-05S"]], icon: 1975),
        eq("neteq-1993", "It's almost unbelievable that you would choose to face me.", .unique, .mixed, groups: [["Frieza Saga (Z)"]], icon: 1993),
        eq("neteq-1996", "Your arrogance has spelled the end!", .unique, .mixed, groups: [["Zamasu", "DBL79-04S"]], icon: 1996),
        eq("neteq-1997", "I understand, yet it's so tragic.", .unique, .mixed, groups: [["Future", "PUR"]], icon: 1997),
        eq("neteq-2013", "What the heck happened?!", .unique, .mixed, groups: [["GT", "RED"]], icon: 2013),
        eq("neteq-2030", "It's flowing in from every living thing in this world!", .unique, .mixed, groups: [["Weapon Wielder", "GRN"]], icon: 2030),
        eq("neteq-2047", "Ace Up the Sleeve", .unique, .mixed, groups: [["DAIMA", "PUR"]], icon: 2047),
        eq("neteq-2049", "Right, then!", .unique, .mixed, groups: [["DAIMA"]], icon: 2049),
        eq("neteq-2050", "Ready to do this for real?", .unique, .mixed, groups: [["DAIMA"]], icon: 2050),
        eq("neteq-2053", "Full-Powered Focus", .unique, .mixed, groups: [["DAIMA"]], icon: 2053),
        eq("neteq-2058", "Quit goofing around and find some real work.", .unique, .mixed, groups: [["Event Exclusive"]], icon: 2058),
        eq("neteq-2076", "Give me 10 seconds, Nuova.", .unique, .mixed, groups: [["Goku", "DBL34-01S"]], icon: 2076),
        eq("neteq-2078", "DRAGON BALL XENOVERSE 2", .unique, .mixed, groups: [["DRAGON BALL XENOVERSE 2"]], icon: 2078),
        eq("neteq-2111", "You should try being more direct!", .unique, .mixed, groups: [["Android #17", "DBL67-05S"]], icon: 2111),
        eq("neteq-32003", "ULTRA!! - Legendary Super Saiyan Broly", .platinum, .mixed, groups: [["Broly", "DBL51-03U"]], icon: 32003),
        eq("neteq-32007", "SPARKING!! - Shallot", .platinum, .mixed, groups: [["Shallot"]], icon: 32007),
        eq("neteq-32008", "ULTRA!! - Super Vegito", .platinum, .mixed, groups: [["Vegito", "DBL49-01U"]], icon: 32008),
        eq("neteq-32010", "ULTRA!! - Ultra Instinct -Sign- Goku", .platinum, .mixed, groups: [["Goku", "DBL66-04U"]], icon: 32010),
        eq("neteq-32011", "ULTRA!! - Buu: Kid", .platinum, .mixed, groups: [["Majin Buu", "DBL58-03U"]], icon: 32011),
        eq("neteq-32012", "ULTRA!! - Super Saiyan God SS Vegito", .platinum, .mixed, groups: [["Vegito", "DBL61-01U"]], icon: 32012),
        eq("neteq-32013", "ULTRA!! - Golden Frieza", .platinum, .mixed, groups: [["Frieza", "DBL69-03U"]], icon: 32013),
        eq("neteq-32014", "ULTRA!! - Super Saiyan 2 Gohan (Youth)", .platinum, .mixed, groups: [["Gohan", "DBL68-03U"]], icon: 32014),
        eq("neteq-1128", "Saike Demon", .gold, .mixed, groups: [["RED"]], icon: 1128),
    ]

    private static func eq(_ id: String,
                           _ name: String,
                           _ rank: EquipRank,
                           _ focus: EquipFocus,
                           tags: [String] = [],
                           elements: [ElementType] = [],
                           rarities: [Rarity] = [],
                           characters: [String] = [],
                           styles: [BattleStyle] = [],
                           groups: [[String]] = [],
                           icon: Int) -> AssignableEquip {
        AssignableEquip(id: id, name: name, rank: rank, focus: focus,
                        requiredTags: tags, requiredElements: elements,
                        requiredRarities: rarities, requiredCharacterIDs: characters,
                        requiredStyles: styles, conditionGroups: groups, source: "Catalogue intégré",
                        imageURL: "https://dblegends.net/assets/equips/EqIco_\(icon).webp")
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
        let groups = equip.conditionGroups.filter { !$0.isEmpty }
        if groups.isEmpty { return true }
        return groups.contains { group in group.allSatisfy { matches(label: $0, character: character) } }
    }

    /// Une étiquette dblegends.net est satisfaite par le tag, la couleur, la rareté ou le code de carte.
    static func matches(label: String, character: DBLCharacter) -> Bool {
        let raw = label.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.isEmpty { return true }
        if character.hasTag(raw) { return true }
        if character.code.caseInsensitiveCompare(raw) == .orderedSame { return true }
        let upper = raw.uppercased()
        if upper == character.element.shortName || raw.caseInsensitiveCompare(character.element.displayName) == .orderedSame {
            return true
        }
        switch upper {
        case "LEGEND", "LR", "LEGEND (LR)": return character.rarity == .legend
        case "ULTRA", "UL": return character.rarity == .ultra
        case "SPARKING", "SP": return character.rarity == .sparking || character.rarity == .legendsLimited
        case "LEGENDS LIMITED", "LL": return character.rarity == .legendsLimited
        case "EXTREME", "EX": return character.rarity == .extreme
        case "HERO", "HE": return character.rarity == .hero
        default: return false
        }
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
                conditionGroups: net.conditionLabels,
                source: "dblegends.net",
                imageURL: net.imageURL ?? "https://dblegends.net/assets/equips/EqIco_\(net.id).webp"
            ))
        }
        return items
    }

    static func compatible(for character: DBLCharacter, cache: DBLegendsCache?) -> [AssignableEquip] {
        var result = builtIn.filter { canEquip($0, character: character) }
        if let cache = cache {
            let sides = EquipmentSynergy.sides(for: character, cache: cache)
            let mapped = unified(cache: cache).filter { item in
                guard item.id.hasPrefix("net-"), let netID = Int(item.id.dropFirst(4)),
                      let net = cache.equipment.first(where: { $0.id == netID }) else { return false }
                if !sides.isEmpty {
                    return EquipmentSynergy.canEquip(sides: sides, equipment: net)
                }
                return canEquip(item, character: character)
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
            if item.id.hasPrefix("net-") {
                guard compatible(for: character, cache: cache).contains(where: { $0.id == item.id }) else { continue }
            } else {
                guard canEquip(item, character: character) else { continue }
            }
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
        case .unique: value += 24
        case .platinum: value += 16
        case .awakened: value += 10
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
