import SwiftUI
import UIKit

// MARK: - Cache portraits / icônes

final class PortraitCache {
    static let shared = PortraitCache()

    private let memory = NSCache<NSString, UIImage>()
    private let session: URLSession
    private let diskFolder: URL

    private init() {
        memory.countLimit = 240
        let config = URLSessionConfiguration.default
        config.urlCache = URLCache(memoryCapacity: 16 * 1024 * 1024,
                                   diskCapacity: 80 * 1024 * 1024,
                                   diskPath: "dbl-portrait-urlcache")
        config.requestCachePolicy = .returnCacheDataElseLoad
        session = URLSession(configuration: config)
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        diskFolder = base.appendingPathComponent("DBLPortraits", isDirectory: true)
        try? FileManager.default.createDirectory(at: diskFolder, withIntermediateDirectories: true)
    }

    func image(for urlString: String) async -> UIImage? {
        let key = urlString as NSString
        if let cached = memory.object(forKey: key) { return cached }
        let file = diskFolder.appendingPathComponent(diskName(urlString))
        if let data = try? Data(contentsOf: file), let image = UIImage(data: data) {
            memory.setObject(image, forKey: key)
            return image
        }
        guard let url = URL(string: urlString) else { return nil }
        do {
            let (data, response) = try await session.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) { return nil }
            guard let image = UIImage(data: data) else { return nil }
            memory.setObject(image, forKey: key)
            try? data.write(to: file, options: .atomic)
            return image
        } catch {
            return nil
        }
    }

    private func diskName(_ urlString: String) -> String {
        let allowed = CharacterSet.alphanumerics
        let scalars = urlString.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" }
        return String(scalars.suffix(80))
    }
}

enum DBLegendsImages {
    static let origin = "https://dblegends.net"

    static func absolute(_ path: String?) -> String? {
        guard let path = path, !path.isEmpty else { return nil }
        if path.hasPrefix("http") { return path }
        if path.hasPrefix("/") { return origin + path }
        return origin + "/" + path
    }
}

// MARK: - Portrait personnage

struct CharacterPortraitView: View {
    let character: DBLCharacter?
    var size: CGFloat = 44

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image = image {
                LinearGradient(colors: [Color.black.opacity(0.55), (character?.rarity.color ?? .gray).opacity(0.35)],
                               startPoint: .top, endPoint: .bottom)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                fallback
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.18, style: .continuous)
                .stroke(borderColor, lineWidth: character?.rarity == .legend ? 2.2 : 1.6)
        )
        .task(id: character?.portraitURL) {
            image = nil
            guard let url = character?.portraitURL else { return }
            image = await PortraitCache.shared.image(for: url)
        }
    }

    private var borderColor: Color {
        character?.rarity.color ?? Color.white.opacity(0.2)
    }

    private var fallback: some View {
        ZStack {
            (character?.element.color ?? Color.white).opacity(0.22)
            Text(character?.element.shortName ?? "?")
                .font(.system(size: max(9, size * 0.28), weight: .bold))
                .foregroundColor(character?.element.color ?? .secondary)
        }
    }
}

struct EquipmentIconView: View {
    let imageURL: String?
    var size: CGFloat = 28
    var rank: EquipRank = .other
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6).fill(rank.tint.opacity(0.18))
            if let image = image {
                Image(uiImage: image).resizable().scaledToFit().padding(2)
            } else {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: size * 0.42))
                    .foregroundColor(rank.tint)
            }
        }
        .frame(width: size, height: size)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(rank.tint, lineWidth: 1.4))
        .task(id: imageURL) {
            image = nil
            guard let imageURL = imageURL else { return }
            image = await PortraitCache.shared.image(for: imageURL)
        }
    }
}
