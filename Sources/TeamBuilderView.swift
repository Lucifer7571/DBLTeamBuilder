import SwiftUI

// MARK: - Palette

enum DBLTheme {
    static let background = Color(red: 0.06, green: 0.06, blue: 0.09)
    static let card = Color(red: 0.11, green: 0.11, blue: 0.16)
    static let cardAlt = Color(red: 0.15, green: 0.15, blue: 0.21)
    static let accent = Color(red: 1.0, green: 0.62, blue: 0.15)
    static let leader = Color(red: 1.0, green: 0.82, blue: 0.25)
}

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DBLTheme.card))
    }
}

extension View {
    func dblCard() -> some View { modifier(CardBackground()) }
}

// MARK: - Écran principal

struct TeamBuilderView: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var netService: DBLegendsNetService
    @EnvironmentObject var router: AppRouter

    @State private var pickerSlot: SlotSelection?
    @State private var actionSlot: SlotSelection?
    @State private var showRename = false
    @State private var renameText = ""
    @State private var showDeleteConfirm = false
    @State private var showData = false
    @State private var showScanner = false
    @State private var showBox = false
    @State private var expanded: Set<String> = []
    @State private var showAutoSelect = false
    @State private var lastAutoResult: AutoBuildResult?
    @State private var equipInspectSlot: SlotSelection?
    @State private var autoEquipNotes: [String] = []
    @State private var autoEquipCoreOnly = false

    struct SlotSelection: Identifiable {
        let id: Int
    }

    private var team: SavedTeam? { store.activeTeam }

    private var members: [DBLCharacter?] {
        guard let team = team else { return Array(repeating: nil, count: SavedTeam.slotCount) }
        return store.members(of: team)
    }

    private var analysis: TeamAnalysis {
        SynergyEngine.analyze(slots: members)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    teamSelector
                    autoSelectBar
                    slotGrid
                    if let result = lastAutoResult {
                        autoBreakdownCard(result)
                    }
                    SynergySummaryCard(analysis: analysis)
                    breakdownSection
                    equipmentSection
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 24)
            }
            .background(DBLTheme.background.ignoresSafeArea())
            .navigationTitle("DBL Team Builder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Button { showBox = true } label: { Label("Ma Box (\(store.ownedCount))", systemImage: "shippingbox") }
                        Button { showScanner = true } label: { Label("Scanner ma box (vidéo)", systemImage: "video") }
                        Button { showData = true } label: { Label("Données dblegends.net", systemImage: "arrow.triangle.2.circlepath") }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        router.showHUD = true
                    } label: {
                        Label("HUD", systemImage: "bolt.rectangle")
                    }
                }
            }
            .sheet(item: $pickerSlot) { selection in
                CharacterPickerView(slot: selection.id)
                    .environmentObject(store)
            }
            .sheet(isPresented: $router.showHUD) {
                QuickHUDView()
                    .environmentObject(store)
                    .environmentObject(router)
            }
            .sheet(isPresented: $showData) {
                DBLegendsDataView()
                    .environmentObject(store)
                    .environmentObject(netService)
            }
            .sheet(isPresented: $showScanner) {
                BoxScannerView()
                    .environmentObject(store)
                    .environmentObject(router)
            }
            .sheet(isPresented: $showBox) {
                MyBoxView()
                    .environmentObject(store)
            }
            .sheet(isPresented: $showAutoSelect) {
                AutoSelectSheet(lastResult: $lastAutoResult)
                    .environmentObject(store)
                    .environmentObject(netService)
            }
            .sheet(item: $equipInspectSlot) { selection in
                EquipmentSlotSheet(slot: selection.id)
                    .environmentObject(store)
                    .environmentObject(netService)
            }
            .onAppear { consumePendingAutoBuild() }
            .onChange(of: router.pendingAutoBuildFromBox) { pending in
                if pending { consumePendingAutoBuild() }
            }
            .onChange(of: showScanner) { open in
                if !open { consumePendingAutoBuild() }
            }
            .confirmationDialog(slotDialogTitle, isPresented: Binding(
                get: { actionSlot != nil },
                set: { if !$0 { actionSlot = nil } }
            ), titleVisibility: .visible) {
                if let slot = actionSlot?.id {
                    Button("Remplacer") { pickerSlot = SlotSelection(id: slot) }
                    if slot != 0 && members[slot] != nil {
                        Button("Définir Leader") { store.makeLeader(slot: slot) }
                    }
                    Button("Retirer", role: .destructive) { store.removeMember(at: slot) }
                    Button("Annuler", role: .cancel) {}
                }
            }
            .alert("Renommer l'équipe", isPresented: $showRename) {
                TextField("Nom de l'équipe", text: $renameText)
                Button("OK") { store.renameActiveTeam(to: renameText) }
                Button("Annuler", role: .cancel) {}
            }
            .alert("Supprimer cette équipe ?", isPresented: $showDeleteConfirm) {
                Button("Supprimer", role: .destructive) {
                    if let id = team?.id { store.deleteTeam(id: id) }
                }
                Button("Annuler", role: .cancel) {}
            }
        }
    }

    private var slotDialogTitle: String {
        guard let slot = actionSlot?.id else { return "" }
        if let c = members[slot] { return c.name }
        return "Slot \(slot + 1)"
    }

    private var autoSelectBar: some View {
        VStack(spacing: 8) {
            Button {
                showAutoSelect = true
            } label: {
                Label("Sélection auto", systemImage: "wand.and.stars")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)

            Button {
                runAutoEquip()
            } label: {
                Label("Équipements auto", systemImage: "shield.lefthalf.filled")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(members.compactMap { $0 }.isEmpty)
        }
        .dblCard()
    }

    static func formatBonus(_ value: Double) -> String {
        if value.rounded() == value { return "\(Int(value))%" }
        return String(format: "%.1f%%", value)
    }

    private func autoBreakdownCard(_ result: AutoBuildResult) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Dernière sélection auto").font(.headline)
            HStack(spacing: 6) {
                ForEach(Array(members.enumerated()), id: \.offset) { pair in
                    CharacterPortraitView(character: pair.element, size: 36)
                }
            }
            Text("Bonus de Capacité : \(Self.formatBonus(result.proof.abilityBonus)) · Synergie \(result.proof.synergyScore)/100 · Tag Core \(result.proof.coreTag)")
                .font(.caption.weight(.semibold))
            Text(result.proof.leaderReason).font(.caption)
            ForEach(Array(result.proof.slotReasons.enumerated()), id: \.offset) { pair in
                Text("• " + pair.element).font(.caption)
            }
            Text(result.proof.coreColorLine).font(.caption)
            Text(result.proof.hpBenchLine).font(.caption)
            ForEach(Array(result.proof.zenkaiLines.enumerated()), id: \.offset) { pair in
                Text("• " + pair.element).font(.caption)
            }
            if members.contains(where: { $0 != nil }) {
                Text("Équipements").font(.caption.weight(.semibold)).foregroundColor(.secondary)
                ForEach(Array(members.enumerated()), id: \.offset) { pair in
                    if let character = pair.element {
                        HStack(spacing: 6) {
                            CharacterPortraitView(character: character, size: 22)
                            Text(character.name).font(.caption2).lineLimit(1)
                            Spacer(minLength: 4)
                            ForEach(Array(equippedItems(for: pair.offset).enumerated()), id: \.offset) { item in
                                EquipmentIconView(imageURL: item.element?.imageURL, size: 22, rank: item.element?.rank ?? .other)
                            }
                        }
                    }
                }
            }
        }
        .dblCard()
    }

    private func consumePendingAutoBuild() {
        guard router.pendingAutoBuildFromBox else { return }
        router.pendingAutoBuildFromBox = false
        let request = AutoBuildRequest(mode: .bestTeam,
                                       preferBox: true,
                                       includeEquipment: true,
                                       coreOnlyEquipment: false,
                                       anchorID: nil,
                                       tag: nil)
        if let result = AutoBuilder.build(request: request, store: store, cache: netService.cache) {
            store.applyAutoBuild(result)
            lastAutoResult = result
        }
        showAutoSelect = true
    }

    private func runAutoEquip() {
        guard let packed = AutoBuilder.equipCurrentTeam(store: store, cache: netService.cache, coreOnly: autoEquipCoreOnly) else { return }
        store.applySlotEquips(packed.equips)
        autoEquipNotes = packed.notes
        if var result = lastAutoResult {
            result.equipNotes = packed.notes
            lastAutoResult = result
        } else {
            lastAutoResult = AutoBuildResult(memberIds: team?.memberIds ?? [],
                                             slotEquips: packed.equips,
                                             notes: ["Équipements auto appliqués à l'équipe actuelle."],
                                             usedBox: false,
                                             fallbackNote: nil,
                                             analysis: analysis,
                                             equipNotes: packed.notes,
                                             proof: AutoBuildProof(abilityBonus: analysis.abilityBonus,
                                                                   synergyScore: analysis.synergyScore,
                                                                   coreTag: "équipe actuelle",
                                                                   leaderReason: "Équipements recalculés sans changer les personnages.",
                                                                   slotReasons: [],
                                                                   zenkaiLines: [],
                                                                   hpBenchLine: "",
                                                                   coreColorLine: ""))
        }
    }

    // MARK: Sélecteur d'équipe

    private var teamSelector: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Menu {
                    ForEach(store.teams) { t in
                        Button {
                            store.activeTeamID = t.id
                        } label: {
                            if t.id == team?.id {
                                Label(t.name, systemImage: "checkmark")
                            } else {
                                Text(t.name)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        HStack(spacing: -8) {
                            ForEach(Array(members.prefix(6).enumerated()), id: \.offset) { pair in
                                CharacterPortraitView(character: pair.element, size: 22)
                            }
                        }
                        Text(team?.name ?? "Équipe")
                            .font(.title3.bold())
                            .foregroundColor(.white)
                        Image(systemName: "chevron.down.circle.fill")
                            .foregroundColor(DBLTheme.accent)
                    }
                }
                Spacer()
                Text("\(team?.filledCount ?? 0)/6")
                    .font(.subheadline.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            HStack(spacing: 8) {
                Button {
                    store.createTeam()
                } label: {
                    Label("Nouvelle", systemImage: "plus")
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Button {
                    renameText = team?.name ?? ""
                    showRename = true
                } label: {
                    Label("Renommer", systemImage: "pencil")
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Button {
                    if var t = team {
                        t.updatedAt = Date()
                        store.updateTeam(t)
                    }
                } label: {
                    Label("Sauver", systemImage: "square.and.arrow.down")
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer()
                Button(role: .destructive) {
                    showDeleteConfirm = true
                } label: {
                    Image(systemName: "trash")
                }
            }
            .font(.footnote.weight(.semibold))
            .buttonStyle(.bordered)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .labelStyle(.titleAndIcon)
        }
        .dblCard()
    }

    // MARK: Grille des 6 slots

    private var slotGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Équipe").font(.headline)
                Spacer()
                Text("Slots 1–3 : combat · 4–6 : banc")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                ForEach(0..<SavedTeam.slotCount, id: \.self) { slot in
                    SlotCard(slot: slot,
                             character: members[slot],
                             owned: members[slot].map { store.isOwned($0.id) } ?? false,
                             equips: equippedItems(for: slot),
                             onEquipTap: {
                                 if members[slot] != nil { equipInspectSlot = SlotSelection(id: slot) }
                             })
                        .onTapGesture {
                            if members[slot] == nil {
                                pickerSlot = SlotSelection(id: slot)
                            } else {
                                actionSlot = SlotSelection(id: slot)
                            }
                        }
                }
            }
        }
        .dblCard()
    }

    // MARK: Détail par personnage

    private var breakdownSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Bonus reçus par personnage").font(.headline)
            if analysis.breakdowns.isEmpty {
                Text("Ajoute des personnages pour voir le détail.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            ForEach(analysis.breakdowns) { b in
                DisclosureGroup(isExpanded: Binding(
                    get: { expanded.contains(b.id) },
                    set: { value in
                        if value { expanded.insert(b.id) } else { expanded.remove(b.id) }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 6) {
                        StatGrid(buff: b.total)
                        if let r = b.ultraResonance {
                            Text(r.summary)
                                .font(.caption)
                                .foregroundColor(.pink)
                        }
                        if b.sources.isEmpty {
                            Text("Aucun bonus reçu.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        ForEach(b.sources) { s in
                            HStack(alignment: .top, spacing: 6) {
                                Text(s.kind == .zenkai ? "ZK" : "Z")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(s.kind == .zenkai ? Color.orange.opacity(0.35) : Color.blue.opacity(0.35)))
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(s.sourceName).font(.caption.weight(.semibold))
                                    Text("\(s.buffs.summary) · \(s.reason)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                        Divider()
                        Text("Capacité Z : \(b.character.zAbility.description)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        if let zk = b.character.zenkaiAbility {
                            Text("Zenkai : \(zk.description)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        if !b.character.recommendedEquips.isEmpty {
                            Text("Équipements conseillés : " + b.character.recommendedEquips.joined(separator: ", "))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 6)
                } label: {
                    HStack(spacing: 8) {
                        CharacterPortraitView(character: b.character, size: 28)
                        if b.isLeader {
                            Image(systemName: "crown.fill").foregroundColor(DBLTheme.leader).font(.caption)
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(b.character.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text("\(b.zAbilityCount) Capacité(s) Z · \(b.zenkaiCount) Zenkai")
                                .font(.caption2).foregroundColor(.secondary)
                        }
                        Spacer()
                        Text(formatPercent(b.total.mainTotal))
                            .font(.subheadline.monospacedDigit().bold())
                            .foregroundColor(DBLTheme.accent)
                    }
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12).fill(DBLTheme.cardAlt))
            }
        }
        .dblCard()
    }

    private func equipNames(for slot: Int) -> [String] {
        equippedItems(for: slot).map { $0?.name ?? "—" }
    }

    private func equippedItems(for slot: Int) -> [AssignableEquip?] {
        store.equippedIDs(slot: slot).map { id in
            guard !id.isEmpty else { return nil }
            return EquipmentCatalog.item(id: id, cache: netService.cache)
        }
    }

    // MARK: Équipements compatibles

    private var equipmentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Équipements").font(.headline)
                Spacer()
                Button("Équipements auto") { runAutoEquip() }
                    .font(.caption.weight(.semibold))
                    .disabled(members.compactMap { $0 }.isEmpty)
                if netService.equipmentCount == 0 {
                    Button("Synchroniser") { showData = true }
                        .font(.caption.weight(.semibold))
                }
            }
            Text("Catalogue intégré disponible hors ligne. Synchronise dblegends.net pour ajouter les objets du site.")
                .font(.caption)
                .foregroundColor(.secondary)
            Toggle("Équiper seulement le combat", isOn: $autoEquipCoreOnly)
                .font(.caption)
            if !autoEquipNotes.isEmpty {
                ForEach(autoEquipNotes, id: \.self) { note in
                    Text(note).font(.caption2).foregroundColor(.secondary)
                }
            }
            ForEach(Array(members.enumerated()), id: \.offset) { pair in
                if let c = pair.element {
                    Button {
                        equipInspectSlot = SlotSelection(id: pair.offset)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(pair.offset == 0 ? "👑 " : "")\(c.name)")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.white)
                            HStack(spacing: 6) {
                                ForEach(Array(equippedItems(for: pair.offset).enumerated()), id: \.offset) { item in
                                    EquipmentIconView(imageURL: item.element?.imageURL, size: 28, rank: item.element?.rank ?? .other)
                                }
                            }
                            Text(equipNames(for: pair.offset).joined(separator: " · "))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(3)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 10).fill(DBLTheme.cardAlt))
                    }
                    .buttonStyle(.plain)
                }
            }
            if netService.equipmentCount == 0 {
                Text("Les conditions avancées du site seront plus précises après synchronisation.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .dblCard()
    }
}

// MARK: - Carte de slot

struct SlotCard: View {
    let slot: Int
    let character: DBLCharacter?
    let owned: Bool
    var equips: [AssignableEquip?] = []
    var onEquipTap: (() -> Void)? = nil

    private var isLeader: Bool { slot == 0 }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                if isLeader {
                    Label("LEADER", systemImage: "crown.fill")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundColor(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(DBLTheme.leader))
                } else {
                    Text(slot < 3 ? "Combat \(slot + 1)" : "Banc \(slot - 2)")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                Spacer()
                if owned {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.green)
                }
            }
            if let c = character {
                CharacterPortraitView(character: c, size: 52)
                Text(c.name)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .foregroundColor(.white)
                    .frame(minHeight: 44)
                HStack(spacing: 4) {
                    Text(c.rarity.shortName)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(c.rarity.color)
                    if c.isZenkai {
                        Text("ZENKAI")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.orange)
                    }
                }
            } else {
                Image(systemName: "plus.circle")
                    .font(.system(size: 30))
                    .foregroundColor(.secondary)
                    .frame(height: 44)
                Text("Ajouter")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(minHeight: 44)
                Text(" ").font(.system(size: 9))
            }
            if character != nil {
                Button {
                    onEquipTap?()
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 3) {
                            ForEach(Array(equips.enumerated()), id: \.offset) { pair in
                                EquipmentIconView(imageURL: pair.element?.imageURL, size: 22, rank: pair.element?.rank ?? .other)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DBLTheme.cardAlt)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(isLeader ? DBLTheme.leader : (character?.element.color.opacity(0.6) ?? Color.white.opacity(0.08)),
                        lineWidth: isLeader ? 2 : 1)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - Grille de stats

struct StatGrid: View {
    let buff: StatBuff

    private var items: [(String, Double)] {
        [("Strike ATK", buff.strikeAttack), ("Blast ATK", buff.blastAttack),
         ("Strike DEF", buff.strikeDefense), ("Blast DEF", buff.blastDefense),
         ("Max HP", buff.maxHealth), ("Critical", buff.critical)]
    }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 4) {
            ForEach(items, id: \.0) { item in
                VStack(spacing: 1) {
                    Text(item.0).font(.system(size: 9)).foregroundColor(.secondary)
                    Text(formatPercent(item.1))
                        .font(.caption.monospacedDigit().bold())
                        .foregroundColor(item.1 > 0 ? .white : .secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05)))
            }
        }
    }
}

// MARK: - Résumé de synergie

struct SynergySummaryCard: View {
    let analysis: TeamAnalysis

    private var scoreColor: Color {
        switch analysis.synergyScore {
        case 75...: return .green
        case 50..<75: return .yellow
        default: return .orange
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Synergie de l'équipe").font(.headline)
            HStack(spacing: 12) {
                ZStack {
                    Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
                    Circle()
                        .trim(from: 0, to: CGFloat(analysis.synergyScore) / 100)
                        .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(analysis.synergyScore)").font(.title2.bold().monospacedDigit())
                        Text("/100").font(.caption2).foregroundColor(.secondary)
                    }
                }
                .frame(width: 76, height: 76)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Bonus de Capacité ≈ \(Int(analysis.abilityBonus.rounded()))%")
                        .font(.subheadline.weight(.semibold))
                    Text("Moyenne par perso : \(Int(analysis.averageBonusPerMember.rounded()))%")
                        .font(.caption).foregroundColor(.secondary)
                    Text(analysis.hasHPBench ? "Banc HP : " + analysis.hpBenchNames.joined(separator: ", ") : "Banc HP : aucun")
                        .font(.caption)
                        .foregroundColor(analysis.hasHPBench ? .green : .orange)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
            }

            Text("Couverture des 5 couleurs").font(.caption.weight(.semibold)).foregroundColor(.secondary)
            ColorCoverageRow(covered: analysis.coveredElements)

            if !analysis.dominantTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(analysis.dominantTags) { t in
                            Text("\(t.tag) ×\(t.count)")
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(DBLTheme.accent.opacity(0.2)))
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Conseils d'optimisation").font(.caption.weight(.semibold)).foregroundColor(.secondary)
                ForEach(analysis.recommendations, id: \.self) { tip in
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "lightbulb.fill").font(.caption2).foregroundColor(DBLTheme.leader)
                        Text(tip).font(.caption)
                    }
                }
            }
        }
        .dblCard()
    }
}

struct ColorCoverageRow: View {
    let covered: [ElementType]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(ElementType.mainColors) { e in
                let ok = covered.contains(e)
                VStack(spacing: 3) {
                    Circle()
                        .fill(ok ? e.color : Color.white.opacity(0.08))
                        .frame(width: 26, height: 26)
                        .overlay(
                            Image(systemName: ok ? "checkmark" : "xmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(ok ? .white : .secondary)
                        )
                    Text(e.shortName).font(.system(size: 9, weight: .bold)).foregroundColor(ok ? .white : .secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - HUD rapide

struct QuickHUDView: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var router: AppRouter
    @Environment(\.dismiss) private var dismiss

    private var members: [DBLCharacter?] {
        guard let team = store.activeTeam else { return Array(repeating: nil, count: SavedTeam.slotCount) }
        return store.members(of: team)
    }

    var body: some View {
        let analysis = SynergyEngine.analyze(slots: members)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let msg = router.linkMessage {
                        Text(msg).font(.caption).foregroundColor(.orange)
                    }
                    HStack {
                        VStack(alignment: .leading) {
                            Text(store.activeTeam?.name ?? "Équipe")
                                .font(.title2.bold())
                            Text("Synergie \(analysis.synergyScore)/100 · Bonus ≈ \(Int(analysis.abilityBonus.rounded()))%")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(DBLTheme.accent)
                        }
                        Spacer()
                    }

                    Text("COMBAT").font(.caption.bold()).foregroundColor(.secondary)
                    HStack(spacing: 8) {
                        ForEach(0..<3, id: \.self) { i in
                            hudCell(index: i, analysis: analysis)
                        }
                    }
                    Text("BANC").font(.caption.bold()).foregroundColor(.secondary)
                    HStack(spacing: 8) {
                        ForEach(3..<6, id: \.self) { i in
                            hudCell(index: i, analysis: analysis)
                        }
                    }

                    Text("COULEURS").font(.caption.bold()).foregroundColor(.secondary)
                    ColorCoverageRow(covered: analysis.coveredElements)

                    Text("MATCHUPS").font(.caption.bold()).foregroundColor(.secondary)
                    ForEach(analysis.matchupNotes, id: \.self) { note in
                        Text("• " + note).font(.footnote)
                    }

                    Text("CONSEILS").font(.caption.bold()).foregroundColor(.secondary)
                    ForEach(analysis.recommendations.prefix(4), id: \.self) { tip in
                        Text("• " + tip).font(.footnote)
                    }
                }
                .padding()
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("HUD rapide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func hudCell(index: Int, analysis: TeamAnalysis) -> some View {
        let c = members[index]
        let breakdown = analysis.breakdowns.first { $0.slotIndex == index }
        return VStack(spacing: 4) {
            if index == 0 {
                Label("LEADER", systemImage: "crown.fill")
                    .font(.system(size: 9, weight: .heavy))
                    .foregroundColor(DBLTheme.leader)
            }
            if let c = c {
                CharacterPortraitView(character: c, size: 40)
                Text(c.name)
                    .font(.caption.weight(.bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .foregroundColor(.white)
                if let b = breakdown {
                    Text(formatPercent(b.total.mainTotal))
                        .font(.headline.monospacedDigit())
                        .foregroundColor(DBLTheme.accent)
                    Text("Z ×\(b.zAbilityCount) · ZK ×\(b.zenkaiCount)")
                        .font(.system(size: 9))
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Vide").font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 120)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(index == 0 ? DBLTheme.leader : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - Données dblegends.net

struct DBLegendsDataView: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var netService: DBLegendsNetService
    @Environment(\.dismiss) private var dismiss
    @State private var importText = ""
    @State private var detailLimitAll = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Synchronisation") {
                    Text(netService.lastSyncText).font(.caption).foregroundColor(.secondary)
                    LabeledContent("Personnages", value: "\(netService.characterCount)")
                    LabeledContent("Détails chargés", value: "\(netService.detailedCount)")
                    LabeledContent("Équipements", value: "\(netService.equipmentCount)")
                    Button {
                        Task { await netService.syncCatalog(store: store) }
                    } label: {
                        Label("Synchroniser dblegends.net", systemImage: "arrow.triangle.2.circlepath")
                    }
                    .disabled(netService.isWorking)

                    Button {
                        let ids = netService.netIDs(in: store.activeTeam)
                        Task { await netService.loadDetails(forNetIDs: ids, store: store) }
                    } label: {
                        Label("Charger les Capacités Z de l'équipe", systemImage: "square.and.arrow.down")
                    }
                    .disabled(netService.isWorking || netService.netIDs(in: store.activeTeam).isEmpty)

                    Button {
                        let ids = (netService.cache?.characters ?? []).filter { !$0.detailsLoaded }.map { $0.id }
                        Task { await netService.loadDetails(forNetIDs: ids, store: store) }
                    } label: {
                        Label("Compléter tous les détails (long)", systemImage: "tray.and.arrow.down")
                    }
                    .disabled(netService.isWorking || netService.characterCount == 0)

                    if netService.isWorking {
                        HStack {
                            ProgressView()
                            Text(netService.statusMessage).font(.caption)
                        }
                    } else if !netService.statusMessage.isEmpty {
                        Text(netService.statusMessage).font(.caption).foregroundColor(.secondary)
                    }
                    if let err = netService.lastError {
                        Text(err).font(.caption).foregroundColor(.red)
                    }
                }

                Section {
                    TextField("https://dblegends.net/character/392 ou HTML / JSON", text: $importText, axis: .vertical)
                        .lineLimit(2...6)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button("Importer") {
                        let text = importText
                        Task { await netService.importContent(text, store: store) }
                    }
                    .disabled(netService.isWorking || importText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } header: {
                    Text("Import manuel")
                } footer: {
                    Text("Accepte une adresse de page personnage, le HTML enregistré d'une page dblegends.net, ou un instantané JSON exporté par l'app. Les données synchronisées restent disponibles hors ligne.")
                }

                Section("Ce que l'app ne peut pas faire") {
                    Text("iOS empêche une app de lire les données internes de Dragon Ball Legends (bac à sable). La box se récupère via une vidéo de défilement, et les données de jeu via dblegends.net.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Données dblegends.net")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Ma Box

struct MyBoxView: View {
    @EnvironmentObject var store: CharacterStore
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var onlyOwned = false

    private var list: [DBLCharacter] {
        store.allCharacters.filter { c in
            (!onlyOwned || store.isOwned(c.id))
            && (search.isEmpty || c.name.localizedCaseInsensitiveContains(search) || c.code.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Toggle("Afficher seulement Ma Box", isOn: $onlyOwned)
                    Text("\(store.ownedCount) personnage(s) dans Ma Box")
                        .font(.caption).foregroundColor(.secondary)
                }
                ForEach(list) { c in
                    HStack {
                        CharacterPortraitView(character: c, size: 36)
                        VStack(alignment: .leading) {
                            Text(c.name).font(.subheadline)
                            Text("\(c.rarity.shortName) · \(c.element.shortName) · \(c.code)")
                                .font(.caption2).foregroundColor(.secondary)
                        }
                        Spacer()
                        Toggle("", isOn: Binding(
                            get: { store.isOwned(c.id) },
                            set: { store.setOwned(c.id, $0) }
                        ))
                        .labelsHidden()
                    }
                }
            }
            .searchable(text: $search, prompt: "Rechercher")
            .navigationTitle("Ma Box")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}
