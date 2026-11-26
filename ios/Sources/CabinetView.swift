import SwiftUI

struct CabinetView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(state.t("cabLead")).font(.subheadline).foregroundStyle(Theme.muted)
                        .listRowBackground(Color.clear)
                }

                if !state.cabinet.isEmpty {
                    Section {
                        let alerts = state.cabinetAlerts
                        if alerts.isEmpty {
                            Label(state.t("cabOk"), systemImage: "checkmark.seal.fill")
                                .foregroundStyle(.green)
                        }
                        ForEach(alerts) { a in
                            Label(a.text, systemImage: a.level == .serious ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(a.level == .serious ? Theme.red : Theme.amber)
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .listRowBackground(Theme.card)
                }

                Section(state.t("cabTitle")) {
                    if state.cabinet.isEmpty {
                        Text(state.t("cabEmpty")).foregroundStyle(Theme.muted)
                    }
                    ForEach(state.cabinet) { item in
                        if let e = state.lib.byID[item.id] {
                            CabinetRow(item: item, entry: e)
                        }
                    }
                    .onDelete { idx in state.cabinet.remove(atOffsets: idx) }
                }
                .listRowBackground(Theme.card)

                Section {
                    ForEach(state.lib.flagOrder, id: \.self) { f in
                        Toggle(state.lib.flag(f, state.lang), isOn: Binding(
                            get: { state.conditions.contains(f) },
                            set: { on in if on { state.conditions.insert(f) } else { state.conditions.remove(f) } }
                        ))
                    }
                } header: {
                    Text(state.t("condTitle"))
                } footer: {
                    Text(state.t("condLead") + " " + state.t("privateNote"))
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .paperBackground()
            .navigationTitle(state.t("cabTitle"))
            .toolbar {
                if !state.cabinet.isEmpty { EditButton() }
            }
        }
    }
}

struct CabinetRow: View {
    @EnvironmentObject var state: AppState
    let item: CabinetItem
    let entry: Entry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { state.openEntry = entry } label: {
                HStack {
                    Text(L(entry.name, state.lang)).font(.headline).foregroundStyle(Theme.ink)
                    Spacer()
                    if let s = expiryState {
                        Text(s.0).font(.caption.bold())
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(s.1.opacity(0.15), in: Capsule())
                            .foregroundStyle(s.1)
                    }
                }
            }
            .buttonStyle(.plain)
            HStack {
                Text(state.t("expires")).font(.subheadline).foregroundStyle(Theme.muted)
                Spacer()
                if item.expires == nil {
                    Button("+") { state.setExpiry(item.id, Calendar.current.date(byAdding: .year, value: 1, to: .now)) }
                        .buttonStyle(.bordered)
                        .accessibilityLabel(state.t("expires"))
                } else {
                    DatePicker("", selection: Binding(
                        get: { item.expires ?? .now },
                        set: { state.setExpiry(item.id, $0) }
                    ), displayedComponents: .date)
                    .labelsHidden()
                    Button { state.setExpiry(item.id, nil) } label: { Image(systemName: "xmark.circle") }
                        .buttonStyle(.borderless)
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(.vertical, 4)
    }

    var expiryState: (String, Color)? {
        guard let d = item.expires else { return nil }
        let days = d.timeIntervalSinceNow / 86400
        if days < 0 { return (state.t("expired"), Theme.red) }
        if days < 60 { return (state.t("expSoon"), Theme.amber) }
        return nil
    }
}
