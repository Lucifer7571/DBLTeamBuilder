import SwiftUI
import PhotosUI
import AVFoundation
import Vision
import CoreTransferable
import UniformTypeIdentifiers

// MARK: - Import vidéo depuis Photos

/// Copie la vidéo choisie dans un fichier temporaire lisible par AVFoundation.
struct MovieFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            let ext = received.file.pathExtension.isEmpty ? "mov" : received.file.pathExtension
            let dest = FileManager.default.temporaryDirectory
                .appendingPathComponent("dbl-box-\(UUID().uuidString).\(ext)")
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: received.file, to: dest)
            return MovieFile(url: dest)
        }
    }
}

// MARK: - Correspondance de noms

enum BoxNameMatcher {

    static func normalize(_ s: String) -> String {
        let folded = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
        let scalars = folded.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        return String(scalars)
            .split(separator: " ")
            .joined(separator: " ")
    }

    /// Nom de base sans préfixe de rareté ni suffixes ajoutés par l'app (couleur, Zenkai, banc HP).
    static func baseName(_ c: DBLCharacter) -> String {
        var n = c.name
        for prefix in ["LEGEND ", "ULTRA ", "LR ", "LL "] where n.hasPrefix(prefix) {
            n = String(n.dropFirst(prefix.count))
        }
        if let dash = n.range(of: " — ") {
            n = String(n[..<dash.lowerBound])
        }
        let removable = ["GRN", "RED", "YEL", "PUR", "BLU", "LGT", "DRK", "Zenkai", "EX", "LR", "LEGEND", "UL", "LL", "SP", "banc HP"]
        while n.hasSuffix(")"), let open = n.range(of: "(", options: .backwards) {
            let inner = String(n[open.upperBound..<n.index(before: n.endIndex)])
            let parts = inner.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            if !parts.isEmpty && parts.allSatisfy({ removable.contains($0) }) {
                n = String(n[..<open.lowerBound])
            } else {
                break
            }
        }
        return n.trimmingCharacters(in: .whitespaces)
    }

    static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        var cur = Array(repeating: 0, count: b.count + 1)
        for i in 1...a.count {
            cur[0] = i
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
            }
            swap(&prev, &cur)
        }
        return prev[b.count]
    }

    static func similarity(_ a: String, _ b: String) -> Double {
        let ca = Array(a), cb = Array(b)
        let maxLen = max(ca.count, cb.count)
        if maxLen == 0 { return 1 }
        return 1 - Double(levenshtein(ca, cb)) / Double(maxLen)
    }

    struct Candidate {
        let key: String
        let characters: [DBLCharacter]
    }

    static func candidates(from roster: [DBLCharacter]) -> [Candidate] {
        var groups: [String: [DBLCharacter]] = [:]
        for c in roster {
            let key = normalize(baseName(c))
            guard key.count >= 3 else { continue }
            groups[key, default: []].append(c)
        }
        return groups.map { Candidate(key: $0.key, characters: $0.value) }
            .sorted { $0.key.count > $1.key.count }
    }

    /// Cherche les personnages dont le nom (ou le code) apparaît dans les lignes reconnues.
    static func match(lines: [String], candidates: [Candidate]) -> Set<String> {
        var found = Set<String>()
        var normalizedLines = lines.map { normalize($0) }.filter { !$0.isEmpty }
        // lignes adjacentes concaténées (noms coupés sur deux lignes)
        if normalizedLines.count > 1 {
            for i in 0..<(normalizedLines.count - 1) {
                normalizedLines.append(normalizedLines[i] + " " + normalizedLines[i + 1])
            }
        }
        let joinedCodes = lines.joined(separator: " ").uppercased()

        for cand in candidates {
            // code DBL visible ?
            if cand.characters.contains(where: { !$0.code.isEmpty && $0.code.count >= 6 && joinedCodes.contains($0.code.uppercased()) }) {
                found.insert(cand.key)
                continue
            }
            // Codes LEGEND du type DBL92-01L parfois lus sans tiret.
            if cand.characters.contains(where: {
                let compact = $0.code.uppercased().replacingOccurrences(of: "-", with: "")
                return compact.count >= 7 && joinedCodes.replacingOccurrences(of: "-", with: "").contains(compact)
            }) {
                found.insert(cand.key)
                continue
            }
            let threshold = cand.key.count >= 14 ? 0.84 : 0.88
            outer: for line in normalizedLines {
                if line == cand.key || (" " + line + " ").contains(" " + cand.key + " ") {
                    found.insert(cand.key)
                    break
                }
                // comparaison floue sur une fenêtre de même longueur
                if abs(line.count - cand.key.count) <= 3 && line.count >= 4 {
                    if similarity(line, cand.key) >= threshold {
                        found.insert(cand.key)
                        break outer
                    }
                }
            }
        }
        // Si un nom court n'apparaît que comme partie d'un nom plus long détecté
        // (ex. "Goku" dans "Super Saiyan Goku"), on retire le nom court.
        var filtered = found
        for short in found {
            let longerMatches = found.filter { $0 != short && (" " + $0 + " ").contains(" " + short + " ") }
            guard !longerMatches.isEmpty else { continue }
            let standalone = normalizedLines.contains { line in
                let padded = " " + line + " "
                guard padded.contains(" " + short + " ") else { return false }
                return !longerMatches.contains { padded.contains(" " + $0 + " ") }
            }
            if !standalone { filtered.remove(short) }
        }
        return filtered
    }
}

// MARK: - Analyse vidéo

enum BoxVideoAnalyzer {

    static func recognizeText(in image: CGImage) -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US", "fr-FR"]
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return []
        }
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }

    /// Instants échantillonnés : un toutes les `interval` secondes, plafonné à `maxFrames`.
    static func sampleTimes(duration: Double, interval: Double, maxFrames: Int) -> [Double] {
        guard duration > 0 else { return [0] }
        var step = max(0.25, interval)
        if duration / step > Double(maxFrames) {
            step = duration / Double(maxFrames)
        }
        var times: [Double] = []
        var t = 0.0
        while t < duration && times.count < maxFrames {
            times.append(t)
            t += step
        }
        return times
    }
}

// MARK: - Vue

struct BoxScannerView: View {
    @EnvironmentObject var store: CharacterStore
    @EnvironmentObject var router: AppRouter
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?
    @State private var isAnalyzing = false
    @State private var framesDone = 0
    @State private var framesTotal = 0
    @State private var detectedKeys: [String] = []
    @State private var selectedIDs: Set<String> = []
    @State private var candidatesByKey: [String: [DBLCharacter]] = [:]
    @State private var errorMessage: String?
    @State private var addedMessage: String?
    @State private var interval: Double = 0.75
    @State private var analysisTask: Task<Void, Never>?

    private let maxFrames = 120

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    instructions
                    controls
                    if isAnalyzing || framesTotal > 0 {
                        progressCard
                    }
                    if let errorMessage = errorMessage {
                        Text(errorMessage).font(.caption).foregroundColor(.red)
                    }
                    if !isAnalyzing && !detectedKeys.isEmpty {
                        reviewList
                    } else if !isAnalyzing && framesTotal > 0 && detectedKeys.isEmpty {
                        Text("Aucun personnage reconnu. Essaie une vidéo plus lente et bien éclairée, avec les noms visibles.")
                            .font(.caption).foregroundColor(.secondary)
                    }
                    if let addedMessage = addedMessage {
                        Text(addedMessage).font(.subheadline.weight(.semibold)).foregroundColor(.green)
                        Button {
                            router.pendingAutoBuildFromBox = true
                            dismiss()
                        } label: {
                            Label("Construire ma meilleure équipe auto", systemImage: "wand.and.stars")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding()
            }
            .background(DBLTheme.background.ignoresSafeArea())
            .navigationTitle("Scanner ma box")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        analysisTask?.cancel()
                        dismiss()
                    }
                }
            }
            .onChange(of: pickerItem) { item in
                guard let item = item else { return }
                analysisTask?.cancel()
                analysisTask = Task { await analyze(item: item) }
            }
        }
    }

    private var instructions: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Scan par vidéo").font(.headline)
            Text("1. Dans Dragon Ball Legends, ouvre ta liste de personnages.\n2. Lance l'enregistrement d'écran (Centre de contrôle) et fais défiler toute ta box lentement.\n3. Arrête l'enregistrement, puis importe la vidéo ici.")
                .font(.caption)
                .foregroundColor(.secondary)
            Text("L'app lit des images de la vidéo et reconnaît les noms. iOS ne permet pas de lire directement le contenu du jeu : seule la vidéo que tu fournis est analysée.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .dblCard()
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            PhotosPicker(selection: $pickerItem, matching: .videos, photoLibrary: .shared()) {
                Label("Importer une vidéo de ma box", systemImage: "video.badge.plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isAnalyzing)

            HStack {
                Text("Intervalle : \(String(format: "%.2f", interval)) s")
                    .font(.caption)
                Slider(value: $interval, in: 0.5...1.5, step: 0.25)
                    .disabled(isAnalyzing)
            }
            Text("Maximum \(maxFrames) images analysées par vidéo.")
                .font(.caption2).foregroundColor(.secondary)

            if isAnalyzing {
                Button(role: .destructive) {
                    analysisTask?.cancel()
                } label: {
                    Label("Arrêter l'analyse", systemImage: "stop.circle")
                }
            }
        }
        .dblCard()
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            ProgressView(value: Double(framesDone), total: Double(max(framesTotal, 1)))
            HStack {
                Text("Images analysées : \(framesDone)/\(framesTotal)")
                Spacer()
                Text("\(detectedKeys.count) nom(s) détecté(s)")
            }
            .font(.caption.monospacedDigit())
            .foregroundColor(.secondary)
        }
        .dblCard()
    }

    private var reviewList: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Vérification").font(.headline)
            Text("Coche les personnages à ajouter. Quand plusieurs versions portent le même nom, choisis la bonne couleur.")
                .font(.caption).foregroundColor(.secondary)

            ForEach(detectedKeys, id: \.self) { key in
                let chars = candidatesByKey[key] ?? []
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(chars) { c in
                        Button {
                            if selectedIDs.contains(c.id) { selectedIDs.remove(c.id) } else { selectedIDs.insert(c.id) }
                        } label: {
                            HStack {
                                Image(systemName: selectedIDs.contains(c.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(selectedIDs.contains(c.id) ? .green : .secondary)
                                Circle().fill(c.element.color).frame(width: 10, height: 10)
                                VStack(alignment: .leading) {
                                    Text(c.name).font(.subheadline).foregroundColor(.white)
                                    Text("\(c.rarity.shortName) · \(c.element.shortName) · \(c.code)")
                                        .font(.caption2).foregroundColor(.secondary)
                                }
                                Spacer()
                                if store.isOwned(c.id) {
                                    Text("Déjà dans Ma Box").font(.caption2).foregroundColor(.green)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 10).fill(DBLTheme.cardAlt))
            }

            Button {
                store.addToBox(Array(selectedIDs))
                addedMessage = "\(selectedIDs.count) personnage(s) ajouté(s) à Ma Box."
            } label: {
                Label("Ajouter tous les persos détectés à Ma Box", systemImage: "shippingbox.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
            .disabled(selectedIDs.isEmpty)
        }
        .dblCard()
    }

    // MARK: Analyse

    @MainActor
    private func analyze(item: PhotosPickerItem) async {
        isAnalyzing = true
        errorMessage = nil
        addedMessage = nil
        framesDone = 0
        framesTotal = 0
        detectedKeys = []
        selectedIDs = []
        defer { isAnalyzing = false }

        do {
            guard let movie = try await item.loadTransferable(type: MovieFile.self) else {
                errorMessage = "Impossible de charger la vidéo."
                return
            }
            let roster = store.allCharacters
            let candidates = BoxNameMatcher.candidates(from: roster)
            candidatesByKey = Dictionary(uniqueKeysWithValues: candidates.map { ($0.key, $0.characters) })

            let asset = AVURLAsset(url: movie.url)
            let durationTime = try await asset.load(.duration)
            let duration = CMTimeGetSeconds(durationTime)
            let times = BoxVideoAnalyzer.sampleTimes(duration: duration.isFinite ? duration : 0, interval: interval, maxFrames: maxFrames)
            framesTotal = times.count

            let generator = AVAssetImageGenerator(asset: asset)
            generator.appliesPreferredTrackTransform = true
            generator.maximumSize = CGSize(width: 1400, height: 1400)
            generator.requestedTimeToleranceBefore = CMTime(seconds: 0.2, preferredTimescale: 600)
            generator.requestedTimeToleranceAfter = CMTime(seconds: 0.2, preferredTimescale: 600)

            var found = Set<String>()
            for t in times {
                if Task.isCancelled { break }
                let time = CMTime(seconds: t, preferredTimescale: 600)
                let lines: [String] = await Task.detached(priority: .userInitiated) {
                    guard let cg = try? generator.copyCGImage(at: time, actualTime: nil) else { return [] }
                    return BoxVideoAnalyzer.recognizeText(in: cg)
                }.value
                let matched = BoxNameMatcher.match(lines: lines, candidates: candidates)
                found.formUnion(matched)
                framesDone += 1
                detectedKeys = found.sorted()
            }

            // Présélection : si un nom correspond à une seule version, on la coche.
            var preselect = Set<String>()
            for key in found {
                let chars = candidatesByKey[key] ?? []
                if chars.count == 1, let only = chars.first { preselect.insert(only.id) }
            }
            selectedIDs = preselect
            try? FileManager.default.removeItem(at: movie.url)
        } catch {
            errorMessage = "Erreur pendant l'analyse : \(error.localizedDescription)"
        }
    }
}
