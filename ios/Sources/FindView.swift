import SwiftUI

struct FindView: View {
    @EnvironmentObject var state: AppState
    @State private var query = ""
    @State private var category: String?

    var results: [Entry] { state.lib.search(query, category: category) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ChipButton(title: state.t("catAll"), selected: category == nil) { category = nil }
                            ForEach(state.lib.categories, id: \.self) { c in
                                ChipButton(title: state.lib.cat(c, state.lang), selected: category == c) {
                                    category = category == c ? nil : c
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    .listRowBackground(Color.clear)

                    HealthBar()
                        .listRowBackground(Color.clear)
                }

                Section {
                    if results.isEmpty {
                        Text(state.t("noResults")).foregroundStyle(Theme.muted)
                    }
                    ForEach(results) { e in
                        Button { state.openEntry = e } label: { EntryRow(entry: e) }
                            .buttonStyle(.plain)
                    }
                } header: {
                    Text(state.t("results", String(results.count)))
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .paperBackground()
            .navigationTitle("HomeRx")
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: state.t("searchPh"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { LanguageMenu() }
            }
        }
    }
}

struct EntryRow: View {
    @EnvironmentObject var state: AppState
    let entry: Entry

    var body: some View {
        let hits = state.hits(entry)
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(entry.isSupplement ? Theme.amber : Theme.blue)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(L(entry.name, state.lang)).font(.headline).foregroundStyle(Theme.ink)
                    if state.inCabinet(entry.id) {
                        Image(systemName: "cross.case.fill").font(.caption).foregroundStyle(Theme.blue)
                            .accessibilityLabel(state.t("inCab"))
                    }
                }
                if let b = entry.brands, !b.isEmpty {
                    Text(b.prefix(3).joined(separator: " · ")).font(.subheadline).foregroundStyle(Theme.muted)
                }
                Text(L(entry.uses, state.lang)).font(.footnote).foregroundStyle(Theme.muted).lineLimit(2)
                if !hits.isEmpty {
                    Label(hits.map { state.lib.flag($0, state.lang) }.joined(separator: ", "), systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.amber)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    var icon: String {
        if entry.isGuide { return "shield.lefthalf.filled" }
        if entry.isSupplement { return "leaf" }
        switch entry.category {
        case "skin", "first_aid": return "bandage"
        case "eye_ear": return "eye"
        case "sleep": return "moon.zzz"
        case "children": return "figure.and.child.holdinghands"
        case "stomach", "laxative": return "drop"
        default: return "pills"
        }
    }
}

struct HealthBar: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "heart.text.square").font(.title2).foregroundStyle(Theme.blue)
            VStack(alignment: .leading, spacing: 6) {
                if state.conditions.isEmpty {
                    Text(state.t("mineNone")).font(.subheadline)
                } else {
                    Text(state.t("mineSome", state.lib.flagOrder.filter { state.conditions.contains($0) }
                        .map { state.lib.flag($0, state.lang) }.joined(separator: ", ")))
                        .font(.subheadline)
                }
                Button(state.conditions.isEmpty ? state.t("mineEdit") : state.t("mineChange")) { state.tab = 1 }
                    .font(.subheadline.bold())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.blue.opacity(0.07), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct LanguageMenu: View {
    @EnvironmentObject var state: AppState
    var body: some View {
        Menu {
            Picker("Language", selection: $state.lang) {
                ForEach(Lang.allCases) { Text($0.label).tag($0) }
            }
        } label: {
            Label(state.lang.label, systemImage: "character.bubble")
        }
    }
}
