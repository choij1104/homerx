import SwiftUI
import CoreSpotlight

struct CabinetItem: Codable, Hashable, Identifiable {
    let id: String
    var expires: Date?
}

struct CabinetAlert: Identifiable, Hashable {
    enum Level { case serious, caution }
    let id = UUID()
    let level: Level
    let text: String
}

/// User choices, kept only on this device (UserDefaults). Nothing is sent anywhere.
@MainActor
final class AppState: ObservableObject {
    @Published var lang: Lang { didSet { defaults.set(lang.rawValue, forKey: "lang"); indexSpotlight() } }
    @Published var textSize: Int { didSet { defaults.set(textSize, forKey: "size") } }
    @Published var acceptedNotice: Bool { didSet { defaults.set(acceptedNotice, forKey: "acceptedNotice") } }
    @Published var cabinet: [CabinetItem] { didSet { save(cabinet, "cabinet") } }
    @Published var conditions: Set<String> { didSet { save(Array(conditions), "conds") } }
    @Published var tab: Int = 0
    @Published var openEntry: Entry?

    private let defaults = UserDefaults.standard
    let lib = Library.shared

    init() {
        lang = Lang(rawValue: defaults.string(forKey: "lang") ?? "") ?? Lang.deviceDefault
        let s = defaults.integer(forKey: "size")
        textSize = s == 0 ? 1 : s
        acceptedNotice = defaults.bool(forKey: "acceptedNotice")
        cabinet = AppState.load([CabinetItem].self, "cabinet") ?? []
        conditions = Set(AppState.load([String].self, "conds") ?? [])
    }

    func t(_ key: String, _ args: String...) -> String {
        var s = lib.t(key, lang)
        for (i, a) in args.enumerated() { s = s.replacingOccurrences(of: "{\(i)}", with: a) }
        return s
    }

    var dynamicType: DynamicTypeSize {
        switch textSize {
        case 2: return .xxLarge
        case 3: return .accessibility2
        default: return .large
        }
    }

    // MARK: cabinet

    func inCabinet(_ id: String) -> Bool { cabinet.contains { $0.id == id } }

    func toggleCabinet(_ id: String) {
        if let i = cabinet.firstIndex(where: { $0.id == id }) {
            cabinet.remove(at: i)
        } else {
            cabinet.append(CabinetItem(id: id, expires: nil))
        }
    }

    func setExpiry(_ id: String, _ date: Date?) {
        guard let i = cabinet.firstIndex(where: { $0.id == id }) else { return }
        cabinet[i].expires = date
    }

    /// Label flags that match the user's health profile.
    func hits(_ e: Entry) -> [String] {
        (e.flags ?? []).filter { conditions.contains($0) || ($0 == "blood_thinner" && conditions.contains("bleeding")) }
    }

    /// Same checks as the web version: duplicate ingredient, duplicate class, several drowsy medicines,
    /// and label warnings that match the health profile.
    var cabinetAlerts: [CabinetAlert] {
        let items = cabinet.compactMap { lib.byID[$0.id] }
        var out: [CabinetAlert] = []
        var byIng: [String: [String]] = [:]
        for e in items {
            for i in Set(e.ingredients) { byIng[i, default: []].append(L(e.name, lang)) }
        }
        for (ing, names) in byIng.sorted(by: { $0.key < $1.key }) where names.count > 1 {
            out.append(.init(level: .serious, text: t("dupIng", ing, names.joined(separator: ", "))))
        }
        var byCls: [String: [String]] = [:]
        for e in items {
            for c in Set(e.classes ?? []) { byCls[c, default: []].append(L(e.name, lang)) }
        }
        for c in ["nsaid", "decongestant", "ppi", "h2_blocker", "stimulant_laxative", "acetaminophen", "salicylate"] {
            guard let names = byCls[c], names.count > 1 else { continue }
            let covered = out.contains { a in a.level == .serious && names.allSatisfy { a.text.contains($0) } }
            if !covered { out.append(.init(level: .caution, text: t("dupClass", lib.cls(c, lang), names.joined(separator: ", ")))) }
        }
        let nsaidLike = Array(Set((byCls["nsaid"] ?? []) + (byCls["salicylate"] ?? [])))
        if nsaidLike.count > 1 && (byCls["nsaid"]?.count ?? 0) < 2 && (byCls["salicylate"]?.count ?? 0) < 2 {
            out.append(.init(level: .caution, text: t("dupClass", lib.cls("nsaid", lang) + " / " + lib.cls("salicylate", lang), nsaidLike.sorted().joined(separator: ", "))))
        }
        let sedating = Array(Set((byCls["sedating_antihistamine"] ?? []) + (byCls["sleep_aid"] ?? [])))
        if sedating.count > 1 {
            out.append(.init(level: .serious, text: t("sedate", sedating.sorted().joined(separator: ", "))))
        }
        for e in items {
            let h = hits(e)
            if !h.isEmpty {
                out.append(.init(level: .caution, text: t("matchFlag", L(e.name, lang), h.map { lib.flag($0, lang) }.joined(separator: ", "))))
            }
        }
        return out
    }

    var seriousCount: Int { cabinetAlerts.filter { $0.level == .serious }.count }

    // MARK: Spotlight

    func indexSpotlight() {
        let lang = self.lang
        let items: [CSSearchableItem] = lib.data.entries.map { e in
            let a = CSSearchableItemAttributeSet(contentType: .text)
            a.title = L(e.name, lang)
            a.contentDescription = L(e.uses, lang)
            a.keywords = [e.name["en"], e.name["ko"], e.name["ja"]].compactMap { $0 } + (e.brands ?? []) + (e.aka ?? []) + e.ingredients
            return CSSearchableItem(uniqueIdentifier: e.id, domainIdentifier: "medicine", attributeSet: a)
        }
        let index = CSSearchableIndex.default()
        index.deleteSearchableItems(withDomainIdentifiers: ["medicine"]) { _ in
            index.indexSearchableItems(items, completionHandler: nil)
        }
    }

    func open(id: String) {
        guard let e = lib.byID[id] else { return }
        openEntry = e
    }

    // MARK: storage

    private func save<T: Encodable>(_ v: T, _ key: String) {
        defaults.set(try? JSONEncoder().encode(v), forKey: key)
    }
    private static func load<T: Decodable>(_ t: T.Type, _ key: String) -> T? {
        guard let d = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(t, from: d)
    }
}
