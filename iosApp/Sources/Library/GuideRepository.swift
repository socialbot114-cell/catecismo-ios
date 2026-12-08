import Foundation

/// Loads the offline content bundled under `Resources/Content`.
final class BundleGuideRepository {
    static let guideIDs = [
        "o-dom-da-fe", "credo-em-caminho", "sinais-da-graca", "liberdade-e-amor", "escola-da-oracao",
        "a-igreja-viva", "maria-e-o-sim", "conversao-diaria", "esperanca-que-sustenta",
    ]
    static let catechismIDs = ["catecismo-parte-1", "catecismo-parte-2", "catecismo-parte-3", "catecismo-parte-4"]

    private struct PartMetadata: Codable {
        let title: String
        let description: String
        let context: String
    }

    private let bundle: Bundle
    private let lock = NSLock()
    private var cachedCatechism: [Guide]?

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func loadGuides(languageCode: String = "pt-BR") throws -> [Guide] {
        let authored = try Self.guideIDs.map { id -> Guide in
            var guide: Guide = try decode(id, in: "Content/guides/\(languageCode)")
            guide.contentLanguage = languageCode
            return guide
        }
        return try authored + localizedCatechism(languageCode: languageCode)
    }

    func loadPrayerBook(languageCode: String = "pt-BR") throws -> PrayerBook {
        try decode(languageCode, in: "Content/prayers")
    }

    /// The Catechism text is the Portuguese edition in every language; only the part titles are translated.
    private func localizedCatechism(languageCode: String) throws -> [Guide] {
        let parts = try catechismParts()
        guard languageCode != "pt-BR" else { return parts }
        let metadata: [String: [String: PartMetadata]] = try decode("metadata", in: "Content/catechism")
        return parts.map { part in
            guard let localized = metadata[languageCode]?[part.id] else { return part }
            var part = part
            part.title = localized.title
            part.description = localized.description
            part.context = localized.context
            return part
        }
    }

    /// Almost 3,000 paragraphs, identical for every language, so they are decoded only once.
    private func catechismParts() throws -> [Guide] {
        lock.lock()
        defer { lock.unlock() }
        if let cachedCatechism { return cachedCatechism }
        let parts: [Guide] = try Self.catechismIDs.map { try decode($0, in: "Content/catechism") }
        cachedCatechism = parts
        return parts
    }

    private func decode<Value: Decodable>(_ name: String, in subdirectory: String) throws -> Value {
        guard let url = bundle.url(forResource: name, withExtension: "json", subdirectory: subdirectory) else {
            throw BundleResourceError.missing("\(subdirectory)/\(name)")
        }
        do {
            return try JSONDecoder().decode(Value.self, from: Data(contentsOf: url))
        } catch {
            throw BundleResourceError.read("\(subdirectory)/\(name)", error.localizedDescription)
        }
    }
}

enum BundleResourceError: LocalizedError {
    case missing(String)
    case read(String, String)

    var errorDescription: String? {
        switch self {
        case .missing(let name): return "\(name).json"
        case .read(let name, let detail): return "\(name).json: \(detail)"
        }
    }
}
