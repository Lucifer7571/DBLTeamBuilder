import SwiftUI

// MARK: - Feuille Sélection auto

struct AutoSelectSheet: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var netService: DBLegendsNetService
    @Environment(\.dismiss) private var dismiss

    @Binding var lastResult: AutoBuildResult?

    @State private var mode: AutoBuildMode = .bestTeam
    @State private var preferBox = true
    @State private var includeEquipment = true
    @State private var coreOnlyEquipment = false
    @State private var anchorID: String?
    @State private var selectedTag: String?
    @State private var errorText: String?
    @State private var showAnchorPicker = false

    private var ownedCount: Int { store.ownedCount }

    private var poolPreview: [DBLCharacter] {
        AutoBuilder.resolvePool(store: store, preferBox: preferBox).pool
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(AutoBuildMode.allCases) { item in
                        Button {
                            mode = item
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: mode == item ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(mode == item ? DBLTheme.accent : .secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title).foregroundColor(.white).font(.subheadline.weight(.semibold))
                                    Text(item.subtitle).font(.caption).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Mode")
                }

                Section {
                    Toggle("Utiliser Ma Box", isOn: $preferBox)
                    Text(preferBox
                         ? "Ma Box : \(ownedCount) personnage(s). S'il y en a moins de 6, toute la base est utilisée."
                         : "Toute la base : roster intégré, persos synchronisés et personnalisés.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Toggle("Inclure les équipements auto", isOn: $includeEquipment)
                    if includeEquipment {
                        Toggle("Équiper seulement le combat (slots 1–3)", isOn: $coreOnlyEquipment)
                    }
                } header: {
                    Text("Options")
                }

                if mode == .aroundCharacter {
                    Section("Personnage ancre") {
                        Button {
                            showAnchorPicker = true
                        } label: {
                            if let id = anchorID, let c = store.character(id: id) {
                                HStack {
                                    CharacterPortraitView(character: c, size: 32)
                                    Text(c.name).foregroundColor(.white)
                                    Spacer()
                                    Text("Changer").font(.caption).foregroundColor(DBLTheme.accent)
                                }
                            } else {
                                Text("Choisir le personnage ancre")
                            }
                        }
                    }
                }

                if mode == .byTag {
                    Section("Tag") {
                        Picker("Tag", selection: Binding(
                            get: { selectedTag ?? store.availableTags.first ?? "Saiyan" },
                            set: { selectedTag = $0 }
                        )) {
                            ForEach(store.availableTags, id: \.self) { tag in
                                Text(tag).tag(tag)
                            }
                        }
                    }
                }

                Section {
                    Button {
                        runAuto()
                    } label: {
                        Label("Tout sélectionner automatiquement", systemImage: "wand.and.stars")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .disabled(!canRun)
                    if let errorText = errorText {
                        Text(errorText).font(.caption).foregroundColor(.red)
                    }
                }

                if let result = lastResult {
                    Section("Preuve de synergie") {
                        Text("Bonus de Capacité : \(result.proof.abilityBonus == result.proof.abilityBonus.rounded() ? "\(Int(result.proof.abilityBonus))%" : String(format: "%.1f%%", result.proof.abilityBonus)) · Synergie \(result.proof.synergyScore)/100")
                            .font(.caption.weight(.semibold))
                        Text("Tag Core : \(result.proof.coreTag)").font(.caption)
                        Text(result.proof.leaderReason).font(.caption)
                        ForEach(Array(result.proof.slotReasons.enumerated()), id: \.offset) { pair in
                            Text(pair.element).font(.caption)
                        }
                        Text(result.proof.coreColorLine).font(.caption)
                        Text(result.proof.hpBenchLine).font(.caption)
                        ForEach(Array(result.proof.zenkaiLines.enumerated()), id: \.offset) { pair in
                            Text(pair.element).font(.caption)
                        }
                    }
                    if !result.equipNotes.isEmpty {
                        Section("Équipements choisis") {
                            ForEach(Array(result.memberIds.enumerated()), id: \.offset) { pair in
                                if let character = store.character(id: pair.element) {
                                    HStack(spacing: 6) {
                                        CharacterPortraitView(character: character, size: 28)
                                        Text(character.name).font(.caption).lineLimit(1)
                                        Spacer(minLength: 4)
                                        ForEach(0..<SavedTeam.equipSlotCount, id: \.self) { index in
                                            let row = pair.offset < result.slotEquips.count ? result.slotEquips[pair.offset] : []
                                            let id = index < row.count ? row[index] : ""
                                            let item = id.isEmpty ? nil : EquipmentCatalog.item(id: id, cache: netService.cache)
                                            EquipmentIconView(imageURL: item?.imageURL, size: 24, rank: item?.rank ?? .other)
                                        }
                                    }
                                }
                            }
                            ForEach(Array(result.equipNotes.enumerated()), id: \.offset) { pair in
                                Text(pair.element).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Sélection auto")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .sheet(isPresented: $showAnchorPicker) {
                AnchorPickerView(characters: poolPreview, selectedID: $anchorID)
                    .environmentObject(store)
            }
            .onAppear {
                if selectedTag == nil { selectedTag = store.availableTags.first }
            }
        }
    }

    private var canRun: Bool {
        if poolPreview.count < SavedTeam.slotCount && AutoBuilder.ownedCharacters(from: store).count < SavedTeam.slotCount && preferBox {
            // fallback to full roster still possible if full roster >= 6
            return store.allCharacters.count >= SavedTeam.slotCount
        }
        if mode == .aroundCharacter { return anchorID != nil }
        if mode == .byTag { return !(selectedTag ?? "").isEmpty }
        return store.allCharacters.count >= SavedTeam.slotCount
    }

    private func runAuto() {
        errorText = nil
        let request = AutoBuildRequest(mode: mode,
                                       preferBox: preferBox,
                                       includeEquipment: includeEquipment,
                                       coreOnlyEquipment: coreOnlyEquipment,
                                       anchorID: anchorID,
                                       tag: selectedTag)
        guard let result = AutoBuilder.build(request: request, store: store, cache: netService.cache) else {
            errorText = "Impossible de construire une équipe de 6 avec ces options."
            return
        }
        store.applyAutoBuild(result)
        lastResult = result
    }
}

struct AnchorPickerView: View {
    @Environment(\.dismiss) private var dismiss
    let characters: [DBLCharacter]
    @Binding var selectedID: String?
    @State private var search = ""

    private var filtered: [DBLCharacter] {
        let list = characters.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        guard !search.isEmpty else { return list }
        return list.filter { $0.name.localizedCaseInsensitiveContains(search) || $0.code.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { c in
                Button {
                    selectedID = c.id
                    dismiss()
                } label: {
                    HStack {
                        CharacterPortraitView(character: c, size: 36)
                        VStack(alignment: .leading) {
                            Text(c.name).foregroundColor(.white)
                            Text("\(c.rarity.shortName) · \(c.element.shortName)").font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        if selectedID == c.id {
                            Image(systemName: "checkmark").foregroundColor(DBLTheme.accent)
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Nom ou code")
            .navigationTitle("Personnage ancre")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Inspection / échange d'équipement

struct EquipmentSlotSheet: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var netService: DBLegendsNetService
    @Environment(\.dismiss) private var dismiss

    let slot: Int
    @State private var pickingIndex: Int?

    private var character: DBLCharacter? {
        guard let team = store.activeTeam else { return nil }
        return store.character(id: team.slots[slot])
    }

    var body: some View {
        NavigationStack {
            List {
                if let character = character {
                    Section {
                        Text(character.name).font(.headline)
                        Text("\(character.rarity.shortName) · \(character.element.shortName) · \(character.style.displayName)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Section("3 emplacements") {
                        ForEach(0..<SavedTeam.equipSlotCount, id: \.self) { index in
                            let id = store.equippedIDs(slot: slot)[index]
                            Button {
                                pickingIndex = index
                            } label: {
                                HStack {
                                    Text("Équip. \(index + 1)")
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    if id.isEmpty {
                                        Text("Vide").foregroundColor(.secondary)
                                    } else if let item = EquipmentCatalog.item(id: id, cache: netService.cache) {
                                        EquipmentIconView(imageURL: item.imageURL, size: 28, rank: item.rank)
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text(item.name).foregroundColor(.white).multilineTextAlignment(.trailing)
                                            Text("\(item.rank.label) · \(item.focus.label)")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                    } else {
                                        Text(id).foregroundColor(.white)
                                    }
                                }
                            }
                        }
                    }
                    Section {
                        Button("Retirer les 3 équipements") {
                            for i in 0..<SavedTeam.equipSlotCount {
                                store.setEquip(nil, at: slot, equipIndex: i)
                            }
                        }
                    }
                } else {
                    Text("Aucun personnage dans ce slot.")
                }
            }
            .navigationTitle("Équipements")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .sheet(item: Binding(
                get: { pickingIndex.map { EquipPickTarget(id: $0) } },
                set: { pickingIndex = $0?.id }
            )) { target in
                if let character = character {
                    EquipPickerList(character: character, slot: slot, equipIndex: target.id)
                        .environmentObject(store)
                        .environmentObject(netService)
                }
            }
        }
    }
}

private struct EquipPickTarget: Identifiable {
    let id: Int
}

struct EquipPickerList: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var netService: DBLegendsNetService
    @Environment(\.dismiss) private var dismiss

    let character: DBLCharacter
    let slot: Int
    let equipIndex: Int
    @State private var search = ""

    private var items: [AssignableEquip] {
        let all = EquipmentCatalog.compatible(for: character, cache: netService.cache)
            .sorted { EquipmentCatalog.score($0, character: character, slot: slot) > EquipmentCatalog.score($1, character: character, slot: slot) }
        guard !search.isEmpty else { return all }
        return all.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                Button("Laisser vide") {
                    store.setEquip(nil, at: slot, equipIndex: equipIndex)
                    dismiss()
                }
                ForEach(items) { item in
                    Button {
                        store.setEquip(item.id, at: slot, equipIndex: equipIndex)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            EquipmentIconView(imageURL: item.imageURL, size: 32, rank: item.rank)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).foregroundColor(.white)
                                Text("\(item.rank.label) · \(item.focus.label) · \(item.conditionSummary)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Text(item.source).font(.caption2).foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .searchable(text: $search, prompt: "Nom d'équipement")
            .navigationTitle("Choisir un équipement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
        }
    }
}
