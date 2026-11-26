import SwiftUI

struct DetailView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let entry: Entry
    @State private var showPharmacist = false

    private static let keys: [String: [String]] = [
        "bp": ["blood pressure"], "heart": ["heart"], "kidney": ["kidney"], "liver": ["liver"],
        "stomach": ["stomach", "ulcer", "bleeding problem"], "bleeding": ["bleeding", "blood thinn", "anticoagul", "warfarin"],
        "blood_thinner": ["blood thinn", "anticoagul", "warfarin"], "diabetes": ["diabetes"], "glaucoma": ["glaucoma"],
        "prostate": ["prostate", "urinat"], "thyroid": ["thyroid"], "asthma": ["asthma"], "pregnancy": ["pregnan", "breast"],
        "alcohol": ["alcohol", "drinks"], "seniors": ["65", "older"],
    ]

    var body: some View {
        let lang = state.lang
        let hits = state.hits(entry)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L(entry.name, lang)).font(.largeTitle.bold()).foregroundStyle(Theme.ink)
                        let names = ([lang != .en ? entry.name["en"] : nil].compactMap { $0 }) + (entry.aka ?? [])
                        if !names.isEmpty {
                            Text("\(state.t("alsoCalled")): \(names.joined(separator: ", "))").font(.subheadline).foregroundStyle(Theme.muted)
                        }
                        if let b = entry.brands, !b.isEmpty {
                            Text("\(state.t("seenAs")): \(b.joined(separator: ", "))").font(.subheadline).foregroundStyle(Theme.muted)
                        }
                    }

                    if !hits.isEmpty {
                        NoteBox(title: state.t("forYou"), text: hits.map { state.lib.flag($0, lang) }.joined(separator: ", "), tint: Theme.amber)
                    }

                    factsPanel(hits: hits)

                    if let n = entry.supplement_note {
                        NoteBox(title: state.t("evidence"), text: L(n, lang))
                    }
                    if let o = entry.older_adults {
                        NoteBox(title: state.t("older"), text: L(o, lang), tint: state.conditions.contains("seniors") ? Theme.amber : Theme.blue)
                    }

                    VStack(spacing: 10) {
                        if !entry.isGuide {
                            Button {
                                state.toggleCabinet(entry.id)
                            } label: {
                                Label(state.inCabinet(entry.id) ? state.t("inCab") : state.t("addCab"),
                                      systemImage: state.inCabinet(entry.id) ? "checkmark.circle.fill" : "plus.circle")
                                    .frame(maxWidth: .infinity, minHeight: 30)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        Button { showPharmacist = true } label: {
                            Label(state.t("showPharm"), systemImage: "person.text.rectangle")
                                .frame(maxWidth: .infinity, minHeight: 30)
                        }
                        .buttonStyle(.bordered)
                    }

                    if let src = entry.sources, !src.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(state.t("sources")).font(.headline)
                            ForEach(Array(src.enumerated()), id: \.offset) { i, s in
                                if let u = URL(string: s.url) {
                                    Link("\(i + 1). \(s.title)", destination: u).font(.footnote)
                                }
                            }
                            if let v = entry.verified {
                                Text("\(state.t("verified")): \(v)").font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
                .padding()
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(state.t("showClose")) { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: shareText) { Image(systemName: "square.and.arrow.up") }
                }
            }
            .fullScreenCover(isPresented: $showPharmacist) {
                PharmacistView(entry: entry).environmentObject(state)
            }
        }
    }

    // MARK: Drug Facts panel (same order as the U.S. label)

    @ViewBuilder
    func factsPanel(hits: [String]) -> some View {
        let lang = state.lang
        let title = entry.isGuide ? state.t("factsGuide") : entry.isSupplement ? state.t("factsSupp") : state.t("factsDrug")
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.title2.weight(.black)).foregroundStyle(Theme.ink)
            Text(state.t("factsNote")).font(.caption).foregroundStyle(Theme.muted)
            FactsRule(thick: 6)

            if let act = entry.active, !act.isEmpty {
                HStack {
                    Text(state.t("active")).font(.headline)
                    Spacer()
                    Text(state.t("purpose")).font(.headline)
                }
                ForEach(act, id: \.self) { a in
                    HStack(alignment: .top) {
                        Text(entry.isSupplement ? "\(L(entry.name, lang)) — \(state.t("varies"))"
                             : a.ingredient + (a.strength.map { " " + $0 } ?? ""))
                        Spacer(minLength: 12)
                        Text(L(a.purpose, lang)).multilineTextAlignment(.trailing)
                    }
                    .font(.body)
                }
                FactsRule(thick: 2)
            }

            if let u = entry.uses {
                section(state.t("uses")) { Text(L(u, lang)) }
                FactsRule(thick: 2)
            }

            section(state.t("warnings")) {
                VStack(alignment: .leading, spacing: 8) {
                    if let k = entry.key_warning {
                        Text(L(k, lang)).font(.body.bold())
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                    }
                    bullets(state.t("doNotUse"), entry.do_not_use, hits: hits)
                    bullets(state.t("askDoctor"), entry.ask_doctor, hits: hits)
                    bullets(state.t("askPharm"), entry.ask_pharmacist, hits: hits)
                    bullets(state.t("stopUse"), entry.stop_use, hits: [])
                    if let p = entry.pregnancy {
                        Text(state.t("pregnancy")).font(.subheadline.bold())
                        Text(L(p, lang))
                    }
                    if !entry.isSupplement && !entry.isGuide {
                        Text(state.t("keepAway")).font(.body.bold())
                    }
                }
            }

            if entry.directions_adult != nil || entry.max_daily != nil || entry.children != nil {
                FactsRule(thick: 2)
                section(state.t("directions")) {
                    VStack(alignment: .leading, spacing: 8) {
                        row(entry.isSupplement ? state.t("intake") : state.t("adults"), entry.directions_adult)
                        row(entry.isSupplement ? state.t("upper") : state.t("maxDay"), entry.max_daily)
                        row(state.t("children"), entry.children)
                    }
                }
            }
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.ink, lineWidth: 2))
    }

    func section<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline.weight(.heavy))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    func bullets(_ title: String, _ items: [Tri]?, hits: [String]) -> some View {
        if let items, !items.isEmpty {
            Text(title).font(.subheadline.bold())
            ForEach(Array(items.enumerated()), id: \.offset) { _, x in
                let flagged = isFlagged(x, hits)
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                    Text(L(x, state.lang)).fontWeight(flagged ? .bold : .regular)
                }
                .padding(.horizontal, flagged ? 6 : 0)
                .background(flagged ? Theme.amber.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 4))
            }
        }
    }

    @ViewBuilder
    func row(_ label: String, _ value: Tri?) -> some View {
        if let value {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.subheadline.bold())
                Text(L(value, state.lang))
            }
        }
    }

    func isFlagged(_ x: Tri, _ hits: [String]) -> Bool {
        let s = (x["en"] ?? "").lowercased()
        return hits.contains { f in (DetailView.keys[f] ?? []).contains { s.contains($0) } }
    }

    var shareText: String {
        let lang = state.lang
        var lines = [L(entry.name, lang)]
        lines += (entry.active ?? []).map { "\($0.ingredient) \($0.strength ?? "") — \(L($0.purpose, lang))" }
        if let k = entry.key_warning { lines.append(L(k, lang)) }
        lines.append(state.t("factsNote"))
        lines.append("— HomeRx")
        return lines.joined(separator: "\n")
    }
}

/// Large English text for the pharmacist counter.
struct PharmacistView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let entry: Entry?
    var phrase: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Spacer()
            if let phrase {
                Text(phrase).font(.system(size: 40, weight: .bold))
            } else if let entry {
                Text(state.t("showQ")).font(.system(size: 34, weight: .bold))
                Text(entry.name["en"] ?? "").font(.system(size: 30, weight: .heavy)).foregroundStyle(Theme.blue)
                let ings = entry.ingredients.joined(separator: ", ")
                if !ings.isEmpty { Text(ings).font(.title2) }
                if state.lang != .en { Text(state.t("showTr")).font(.title3).foregroundStyle(Theme.muted) }
            }
            Spacer()
            Button { dismiss() } label: {
                Text(state.t("showClose")).font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
        }
        .minimumScaleFactor(0.5)
        .padding(24)
        .foregroundStyle(Theme.ink)
        .background(Theme.card.ignoresSafeArea())
        .dynamicTypeSize(.large)
    }
}
