import SwiftUI

struct CharacterPickerView: View {
    @EnvironmentObject var store: CharacterStore
    @Environment(\.dismiss) private var dismiss

    let slot: Int

    @State private var search = ""
    @State private var elementFilter: ElementType?
    @State private var rarityFilter: Rarity?
    @State private var tagFilter: String?
    @State private var onlyOwned = false
    @State private var showCustomCreator = false

    private var usedIDs: Set<String> {
        guard let team = store.activeTeam else { return [] }
        return Set(team.slots.compactMap { $0 })
    }

    private var filtered: [DBLCharacter] {
        store.allCharacters.filter { c in
            if let e = elementFilter, c.element != e { return false }
            if let r = rarityFilter, c.rarity != r { return false }
            if let t = tagFilter, !c.hasTag(t) { return false }
            if onlyOwned && !store.isOwned(c.id) { return false }
            if !search.isEmpty {
                let q = search.lowercased()
                let hay = (c.name + " " + c.code + " " + c.tags.joined(separator: " ")).lowercased()
                if !hay.contains(q) { return false }
            }
            return true
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                filters
                List {
                    Section {
                        Button {
                            showCustomCreator = true
                        } label: {
                            Label("Créer un perso personnalisé", systemImage: "person.badge.plus")
                        }
                        if store.activeTeam?.slots[slot] != nil {
                            Button(role: .destructive) {
                                store.removeMember(at: slot)
                                dismiss()
                            } label: {
                                Label("Retirer le personnage de ce slot", systemImage: "minus.circle")
                            }
                        }
                    }
                    Section("\(filtered.count) personnage(s)") {
                        ForEach(filtered) { c in
                            Button {
                                store.setMember(c.id, at: slot)
                                dismiss()
                            } label: {
                                CharacterRow(character: c,
                                             inTeam: usedIDs.contains(c.id),
                                             owned: store.isOwned(c.id))
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    store.toggleOwned(c.id)
                                } label: {
                                    Label(store.isOwned(c.id) ? "Retirer de Ma Box" : "Ma Box", systemImage: "shippingbox")
                                }
                                .tint(.green)
                            }
                            .swipeActions(edge: .trailing) {
                                if c.isCustom {
                                    Button(role: .destructive) {
                                        store.deleteCustomCharacter(id: c.id)
                                    } label: {
                                        Label("Supprimer", systemImage: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .searchable(text: $search, prompt: "Nom, code ou tag")
            .navigationTitle(slot == 0 ? "Choisir le Leader" : "Slot \(slot + 1)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .sheet(isPresented: $showCustomCreator) {
                CustomCharacterEditor()
                    .environmentObject(store)
            }
        }
    }

    private var filters: some View {
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    FilterChip(title: "Toutes", selected: elementFilter == nil, color: DBLTheme.accent) { elementFilter = nil }
                    ForEach(ElementType.allCases) { e in
                        FilterChip(title: e.shortName, selected: elementFilter == e, color: e.color) {
                            elementFilter = elementFilter == e ? nil : e
                        }
                    }
                }
                .padding(.horizontal, 12)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    FilterChip(title: "Toutes raretés", selected: rarityFilter == nil, color: DBLTheme.accent) { rarityFilter = nil }
                    ForEach(Rarity.allCases.sorted { $0.sortPriority < $1.sortPriority }) { r in
                        FilterChip(title: r == .legend ? "LR LEGEND" : r.shortName, selected: rarityFilter == r, color: r.color) {
                            rarityFilter = rarityFilter == r ? nil : r
                        }
                    }
                    FilterChip(title: "Ma Box", selected: onlyOwned, color: .green) { onlyOwned.toggle() }
                    Menu {
                        Button("Tous les tags") { tagFilter = nil }
                        ForEach(store.availableTags, id: \.self) { t in
                            Button(t) { tagFilter = t }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "tag")
                            Text(tagFilter ?? "Tag")
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(tagFilter == nil ? Color.white.opacity(0.08) : DBLTheme.accent.opacity(0.35)))
                    }
                }
                .padding(.horizontal, 12)
            }
        }
        .padding(.top, 6)
    }
}

struct FilterChip: View {
    let title: String
    let selected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(selected ? .black : .white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(selected ? color : Color.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }
}

struct CharacterRow: View {
    let character: DBLCharacter
    let inTeam: Bool
    let owned: Bool

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 6)
                .fill(character.element.color)
                .frame(width: 8, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(character.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                    if owned {
                        Image(systemName: "checkmark.seal.fill").font(.caption2).foregroundColor(.green)
                    }
                }
                Text("\(character.rarity.shortName) · \(character.element.shortName) · \(character.style.displayName)" + (character.isZenkai ? " · Zenkai" : "") + (character.isCustom ? " · Perso" : ""))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(character.tags.prefix(5).joined(separator: ", "))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                Text("Z : " + character.zAbility.summaryOrDescription)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            if inTeam {
                Text("Dans l'équipe")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(DBLTheme.accent)
            }
        }
    }
}

extension ZAbility {
    var summaryOrDescription: String {
        if buffs.isZero { return description }
        return "\(buffs.summary) → \(targetTags.joined(separator: " / "))"
    }
}

// MARK: - Création d'un personnage personnalisé

struct CustomCharacterEditor: View {
    @EnvironmentObject var store: CharacterStore
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var code = ""
    @State private var rarity: Rarity = .sparking
    @State private var element: ElementType = .red
    @State private var style: BattleStyle = .melee
    @State private var tagsText = ""

    @State private var zTagsText = ""
    @State private var zStrikeAtk = ""
    @State private var zBlastAtk = ""
    @State private var zStrikeDef = ""
    @State private var zBlastDef = ""
    @State private var zHP = ""
    @State private var zCrit = ""

    @State private var hasZenkai = false
    @State private var zkElement: ElementType = .red
    @State private var zkTag = ""
    @State private var zkStrikeAtk = ""
    @State private var zkBlastAtk = ""
    @State private var zkStrikeDef = ""
    @State private var zkBlastDef = ""
    @State private var zkHP = ""

    @State private var ultraTag = ""
    @State private var equipsText = ""

    private func number(_ s: String) -> Double {
        Double(s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)) ?? 0
    }

    private func splitList(_ s: String) -> [String] {
        s.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Personnage") {
                    TextField("Nom", text: $name)
                    TextField("Code (ex. DBL73-01U)", text: $code)
                        .textInputAutocapitalization(.characters)
                    Picker("Rareté", selection: $rarity) {
                        ForEach(Rarity.allCases.sorted { $0.sortPriority < $1.sortPriority }) { Text($0.displayName).tag($0) }
                    }
                    Picker("Couleur", selection: $element) {
                        ForEach(ElementType.allCases) { Text("\($0.displayName) (\($0.shortName))").tag($0) }
                    }
                    Picker("Style", selection: $style) {
                        ForEach(BattleStyle.allCases) { Text($0.displayName).tag($0) }
                    }
                    TextField("Tags séparés par des virgules", text: $tagsText)
                }

                Section("Capacité Z") {
                    TextField("Tags ciblés, séparés par des virgules", text: $zTagsText)
                    percentField("Strike Attack %", $zStrikeAtk)
                    percentField("Blast Attack %", $zBlastAtk)
                    percentField("Strike Defense %", $zStrikeDef)
                    percentField("Blast Defense %", $zBlastDef)
                    percentField("Max Health %", $zHP)
                    percentField("Critical %", $zCrit)
                }

                Section("Zenkai") {
                    Toggle("Possède une Capacité Zenkai", isOn: $hasZenkai)
                    if hasZenkai {
                        Picker("Élément ciblé", selection: $zkElement) {
                            ForEach(ElementType.allCases) { Text($0.shortName).tag($0) }
                        }
                        TextField("Tag ciblé", text: $zkTag)
                        percentField("Strike Attack %", $zkStrikeAtk)
                        percentField("Blast Attack %", $zkBlastAtk)
                        percentField("Strike Defense %", $zkStrikeDef)
                        percentField("Blast Defense %", $zkBlastDef)
                        percentField("Max Health %", $zkHP)
                    }
                }

                Section("ULTRA") {
                    TextField("Tag de Power Resonance (optionnel)", text: $ultraTag)
                }

                Section("Équipements conseillés") {
                    TextField("Séparés par des virgules", text: $equipsText)
                }
            }
            .navigationTitle("Perso personnalisé")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Enregistrer") { save() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private func percentField(_ title: String, _ value: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", text: value)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 80)
        }
    }

    private func save() {
        let tags = splitList(tagsText)
        var zTags = splitList(zTagsText)
        if zTags.isEmpty { zTags = tags }
        let z = ZAbility(targetTags: zTags, buffs: StatBuff(
            strikeAttack: number(zStrikeAtk), blastAttack: number(zBlastAtk),
            strikeDefense: number(zStrikeDef), blastDefense: number(zBlastDef),
            maxHealth: number(zHP), critical: number(zCrit)))
        var zenkai: ZenkaiAbility? = nil
        if hasZenkai && !zkTag.trimmingCharacters(in: .whitespaces).isEmpty {
            zenkai = ZenkaiAbility(targetElement: zkElement, targetTag: zkTag.trimmingCharacters(in: .whitespaces), buffs: StatBuff(
                strikeAttack: number(zkStrikeAtk), blastAttack: number(zkBlastAtk),
                strikeDefense: number(zkStrikeDef), blastDefense: number(zkBlastDef),
                maxHealth: number(zkHP)))
        }
        let ultra = ultraTag.trimmingCharacters(in: .whitespaces)
        let character = DBLCharacter(
            id: "custom-" + UUID().uuidString,
            code: code.trimmingCharacters(in: .whitespaces),
            name: name.trimmingCharacters(in: .whitespaces),
            rarity: rarity,
            element: element,
            style: style,
            tags: tags,
            zAbility: z,
            zenkaiAbility: zenkai,
            ultraAbilityTag: ultra.isEmpty ? nil : ultra,
            recommendedEquips: splitList(equipsText),
            isCustom: true)
        store.addCustomCharacter(character)
        dismiss()
    }
}
