import Foundation

typealias Tri = [String: String]

struct Source: Codable, Hashable {
    let title: String
    let url: String
}

struct Active: Codable, Hashable {
    let ingredient: String
    let strength: String?
    let purpose: Tri?
}

struct Entry: Codable, Identifiable, Hashable {
    let id: String
    let kind: String
    let category: String
    let name: Tri
    let aka: [String]?
    let brands: [String]?
    let active: [Active]?
    let uses: Tri?
    let directions_adult: Tri?
    let max_daily: Tri?
    let children: Tri?
    let do_not_use: [Tri]?
    let ask_doctor: [Tri]?
    let ask_pharmacist: [Tri]?
    let stop_use: [Tri]?
    let key_warning: Tri?
    let older_adults: Tri?
    let pregnancy: Tri?
    let flags: [String]?
    let classes: [String]?
    let supplement_note: Tri?
    let sources: [Source]?
    let verified: String?

    var isSupplement: Bool { kind == "supplement" }
    var isGuide: Bool { kind == "guide" }
    var ingredients: [String] { (active ?? []).map(\.ingredient) }
}

struct HomeIngredient: Codable, Hashable {
    let name_en: String
    let amount: String?
}

struct HomeProduct: Codable, Hashable {
    let local: String
    let en: String
}

struct HomeItem: Codable, Identifiable, Hashable {
    var id: String { country + ":" + product.local }
    let country: String
    let product: HomeProduct
    let maker: String?
    let ingredients: [HomeIngredient]
    let us_status: String
    let us_match: [String]?
    let note: Tri?
    let sources: [Source]?
}

struct Dataset: Codable {
    let reviewed: String
    let entries: [Entry]
    let home: [HomeItem]
}

enum Lang: String, CaseIterable, Identifiable {
    case en, ko, ja
    var id: String { rawValue }
    var label: String {
        switch self {
        case .en: return "English"
        case .ko: return "한국어"
        case .ja: return "日本語"
        }
    }
    static var deviceDefault: Lang {
        let code = Locale.preferredLanguages.first?.prefix(2) ?? "en"
        return Lang(rawValue: String(code)) ?? .en
    }
}

/// All bundled content: medicine entries plus interface text in three languages.
final class Library {
    static let shared = Library()

    let data: Dataset
    let byID: [String: Entry]
    private let strings: [String: Any]
    private let searchIndex: [(id: String, name: String, all: String)]

    let categoryOrder = ["pain", "allergy", "cold_cough", "nasal", "eye_ear", "stomach", "laxative", "motion", "skin",
                         "first_aid", "oral", "sleep", "womens", "children", "quit_smoking", "supplement_vitamin",
                         "supplement_mineral", "supplement_herbal", "supplement_other"]
    let flagOrder = ["seniors", "bp", "heart", "kidney", "liver", "stomach", "bleeding", "blood_thinner", "diabetes",
                     "glaucoma", "prostate", "thyroid", "asthma", "pregnancy", "alcohol"]

    private init() {
        let dURL = Bundle.main.url(forResource: "homerx_data", withExtension: "json")!
        data = try! JSONDecoder().decode(Dataset.self, from: Data(contentsOf: dURL))
        let sURL = Bundle.main.url(forResource: "homerx_strings", withExtension: "json")!
        strings = (try? JSONSerialization.jsonObject(with: Data(contentsOf: sURL))) as? [String: Any] ?? [:]
        byID = Dictionary(uniqueKeysWithValues: data.entries.map { ($0.id, $0) })

        let home = data.home
        searchIndex = data.entries.map { e in
            let nameParts = [e.name["en"], e.name["ko"], e.name["ja"]].compactMap { $0 } + (e.brands ?? []) + (e.aka ?? [])
            var all = [e.id] + nameParts + e.ingredients
            all += [e.uses?["en"], e.uses?["ko"], e.uses?["ja"]].compactMap { $0 }
            for h in home where (h.us_match ?? []).contains(where: { e.ingredients.contains($0) }) {
                all += [h.product.local, h.product.en]
            }
            return (e.id, Library.norm(nameParts.joined(separator: "|")), Library.norm(all.joined(separator: "|")))
        }
    }

    static func norm(_ s: String) -> String {
        let folded = s.precomposedStringWithCompatibilityMapping.lowercased()
        return String(folded.filter { !" \t\n-·・,.()".contains($0) })
    }

    var categories: [String] {
        categoryOrder.filter { c in data.entries.contains { $0.category == c } }
    }

    func search(_ query: String, category: String?) -> [Entry] {
        var list = data.entries.filter { category == nil || $0.category == category }
        let q = Library.norm(query)
        guard !q.isEmpty else { return list }
        var score: [String: Int] = [:]
        for x in searchIndex {
            if x.name.contains(q) { score[x.id] = 2 } else if x.all.contains(q) { score[x.id] = 1 }
        }
        list = list.filter { score[$0.id] != nil }
        return list.sorted { (score[$0.id] ?? 0) > (score[$1.id] ?? 0) }
    }

    // MARK: strings

    private func ui(_ lang: Lang) -> [String: Any] {
        ((strings["ui"] as? [String: Any])?[lang.rawValue] as? [String: Any]) ?? [:]
    }
    private func v1(_ lang: Lang) -> [String: Any] {
        ((strings["v1"] as? [String: Any])?[lang.rawValue] as? [String: Any]) ?? [:]
    }

    func t(_ key: String, _ lang: Lang, _ args: String...) -> String {
        var s = (ui(lang)[key] as? String) ?? (v1(lang)[key] as? String) ?? (ui(.en)[key] as? String) ?? key
        for (i, a) in args.enumerated() { s = s.replacingOccurrences(of: "{\(i)}", with: a) }
        return s
    }

    private func sub(_ group: String, _ key: String, _ lang: Lang) -> String {
        ((ui(lang)[group] as? [String: Any])?[key] as? String) ?? ((ui(.en)[group] as? [String: Any])?[key] as? String) ?? key
    }
    func flag(_ k: String, _ lang: Lang) -> String { sub("flag", k, lang) }
    func cls(_ k: String, _ lang: Lang) -> String { sub("cls", k, lang) }
    func cat(_ k: String, _ lang: Lang) -> String { sub("cat", k, lang) }

    private var learn: [String: Any] { strings["learn"] as? [String: Any] ?? [:] }
    func learnList(_ key: String) -> [Tri] {
        (learn[key] as? [[String: String]]) ?? []
    }
    var learnSources: [Source] {
        ((learn["learnSources"] as? [[String: String]]) ?? []).compactMap {
            guard let t = $0["title"], let u = $0["url"] else { return nil }
            return Source(title: t, url: u)
        }
    }
    var phrases: [Tri] { (strings["phrases"] as? [[String: String]]) ?? [] }
    func urgent(_ key: String, _ lang: Lang) -> [String] {
        let all = strings["urgentLists"] as? [String: Any]
        let l = (all?[lang.rawValue] as? [String: Any]) ?? (all?["en"] as? [String: Any])
        return (l?[key] as? [String]) ?? []
    }
}

func L(_ t: Tri?, _ lang: Lang) -> String {
    guard let t else { return "" }
    return t[lang.rawValue] ?? t["en"] ?? ""
}
