import SwiftUI

struct FromHomeView: View {
    @EnvironmentObject var state: AppState
    @State private var country = "KR"
    @State private var query = ""

    var items: [HomeItem] {
        let q = Library.norm(query)
        return state.lib.data.home.filter { $0.country == country }.filter { h in
            q.isEmpty || Library.norm(([h.product.local, h.product.en, h.maker ?? ""] + h.ingredients.map(\.name_en)).joined(separator: "|")).contains(q)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(state.t("homeLead")).font(.subheadline)
                    Picker("", selection: $country) {
                        Text(state.lang == .ja ? "韓国" : state.lang == .ko ? "한국" : "Korea").tag("KR")
                        Text(state.lang == .ja ? "日本" : state.lang == .ko ? "일본" : "Japan").tag("JP")
                    }
                    .pickerStyle(.segmented)
                }
                .listRowBackground(Color.clear)

                Section {
                    if items.isEmpty { Text(state.t("noResults")).foregroundStyle(Theme.muted) }
                    ForEach(items) { h in HomeItemRow(item: h) }
                } footer: {
                    Text(state.t("homeNote"))
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .paperBackground()
            .navigationTitle(state.t("homeTitle"))
            .searchable(text: $query, prompt: state.lang == .ja ? "ロキソニン、イブ、ガスター…" : state.lang == .ko ? "타이레놀, 게보린, 판콜…" : "Tylenol, Loxonin, Geworin…")
        }
    }
}

struct HomeItemRow: View {
    @EnvironmentObject var state: AppState
    let item: HomeItem

    var status: (String, Color) {
        switch item.us_status {
        case "same_ingredient_otc": return (state.t("stSame"), .green)
        case "similar_ingredient_otc": return (state.t("stSim"), Theme.amber)
        default: return (state.t("stNo"), Theme.red)
        }
    }

    var targets: [Entry] {
        let hm = item.us_match ?? []
        let cand = state.lib.data.entries.filter { e in e.kind == "otc" && hm.contains { e.ingredients.contains($0) } }
        let pure = cand.filter { e in e.ingredients.allSatisfy { hm.contains($0) } }
        return Array((pure.isEmpty ? cand : pure).prefix(4))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.product.local).font(.title3.bold())
            Text(item.product.en + (item.maker.map { " · " + $0 } ?? "")).font(.footnote).foregroundStyle(Theme.muted)
            Text(item.ingredients.map { $0.name_en + ($0.amount.map { " " + $0 } ?? "") }.joined(separator: ", ")).font(.subheadline)
            Text(status.0).font(.caption.bold())
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(status.1.opacity(0.15), in: Capsule())
                .foregroundStyle(status.1)
            if let n = item.note { Text(L(n, state.lang)).font(.subheadline) }
            if !targets.isEmpty {
                Text(state.t("openUS")).font(.caption.bold()).foregroundStyle(Theme.muted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(targets) { e in
                            Button(L(e.name, state.lang)) { state.openEntry = e }
                                .buttonStyle(.bordered)
                        }
                    }
                }
            }
            ForEach(item.sources ?? [], id: \.self) { s in
                if let u = URL(string: s.url) { Link(s.title, destination: u).font(.caption) }
            }
        }
        .padding(.vertical, 6)
    }
}
