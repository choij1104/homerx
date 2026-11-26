import SwiftUI

struct LearnView: View {
    @EnvironmentObject var state: AppState
    @State private var phrase: String?

    var body: some View {
        let lang = state.lang
        let lib = state.lib
        NavigationStack {
            List {
                Section {
                    DisclosureGroup(state.t("labelTitle")) {
                        Text(state.t("labelLead")).font(.subheadline)
                        ForEach(Array(lib.learnList("label").enumerated()), id: \.offset) { i, x in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(i + 1)").font(.headline).foregroundStyle(.white)
                                    .frame(width: 26, height: 26).background(Theme.ink, in: Circle())
                                Text(L(x, lang))
                            }
                        }
                    }
                    DisclosureGroup(state.t("olderTitle")) {
                        Text(state.t("olderIntro"))
                        ForEach(1...4, id: \.self) { n in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(state.t("older\(n)Title")).font(.headline)
                                Text(state.t("older\(n)"))
                            }
                        }
                    }
                    DisclosureGroup(state.t("suppTitle")) {
                        Text(state.t("suppIntro"))
                        ForEach(["suppNote1", "suppNote2", "suppNote3"], id: \.self) { k in
                            Label(state.t(k), systemImage: "leaf")
                        }
                    }
                    DisclosureGroup(state.t("measureTitle")) {
                        ForEach(Array(lib.learnList("measure").enumerated()), id: \.offset) { _, x in
                            Label(L(x, lang), systemImage: "eyedropper")
                        }
                    }
                    DisclosureGroup(state.t("disposeTitle")) {
                        ForEach(Array(lib.learnList("dispose").enumerated()), id: \.offset) { _, x in
                            Label(L(x, lang), systemImage: "trash")
                        }
                    }
                    DisclosureGroup(state.t("phraseTitle")) {
                        Text(state.t("phraseIntro")).font(.subheadline)
                        ForEach(Array(lib.phrases.enumerated()), id: \.offset) { _, p in
                            Button { phrase = p["en"] } label: {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(p["en"] ?? "").font(.headline).foregroundStyle(Theme.ink)
                                    if lang != .en { Text(p[lang.rawValue] ?? "").font(.subheadline).foregroundStyle(Theme.muted) }
                                }
                            }
                        }
                    }
                }
                .listRowBackground(Theme.card)

                Section(state.t("sources")) {
                    ForEach(lib.learnSources, id: \.self) { s in
                        if let u = URL(string: s.url) { Link(s.title, destination: u).font(.footnote) }
                    }
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .paperBackground()
            .navigationTitle(state.t("learnTitle"))
            .fullScreenCover(item: Binding(get: { phrase.map { PhraseBox(text: $0) } }, set: { phrase = $0?.text })) { p in
                PharmacistView(entry: nil, phrase: p.text).environmentObject(state)
            }
        }
    }
}

struct PhraseBox: Identifiable {
    let text: String
    var id: String { text }
}

struct HelpView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            List {
                Section {
                    CallRow(title: "911", detail: state.t("call911"), url: "tel:911", tint: Theme.red, icon: "phone.fill")
                    CallRow(title: "Poison Control 1-800-222-1222", detail: state.t("callPoison"), url: "tel:18002221222", tint: Theme.amber, icon: "cross.case.fill")
                    CallRow(title: "988", detail: state.t("call988"), url: "tel:988", tint: Theme.blue, icon: "heart.fill")
                    Link(destination: URL(string: "sms:988")!) {
                        Label("988 — SMS", systemImage: "message.fill")
                    }
                }
                .listRowBackground(Theme.card)

                Section(state.t("urgentTitle")) {
                    Text(state.t("urgentIntro")).font(.subheadline)
                    Text(state.t("urgent1Title")).font(.headline).foregroundStyle(Theme.red)
                    ForEach(state.lib.urgent("urgent911", state.lang), id: \.self) { Label($0, systemImage: "exclamationmark.octagon") }
                    Text(state.t("urgent2Title")).font(.headline).foregroundStyle(Theme.amber)
                    ForEach(state.lib.urgent("urgentCare", state.lang), id: \.self) { Label($0, systemImage: "stethoscope") }
                }
                .listRowBackground(Theme.card)

                Section(state.t("settingsTitle")) {
                    Picker(state.t("settingsTitle"), selection: $state.textSize) {
                        Text(state.t("size1")).tag(1)
                        Text(state.t("size2")).tag(2)
                        Text(state.t("size3")).tag(3)
                    }
                    .pickerStyle(.segmented)
                    Picker("Language · 언어 · 言語", selection: $state.lang) {
                        ForEach(Lang.allCases) { Text($0.label).tag($0) }
                    }
                    Button(state.t("showNotice")) { state.acceptedNotice = false }
                }
                .listRowBackground(Theme.card)

                Section {
                    Text("\(state.t("dataReviewed")) \(state.lib.data.reviewed)")
                    Text(state.t("footerDisclaimer")).font(.footnote)
                    Text(state.t("footerSources")).font(.footnote)
                    Link(state.t("privacy"), destination: URL(string: "https://choij1104.github.io/homerx/privacy.html")!)
                    Text("HomeRx \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") · © 2026 HAKOYA LLC")
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                .listRowBackground(Theme.card)
            }
            .listStyle(.insetGrouped)
            .paperBackground()
            .navigationTitle(state.t("helpTitle"))
        }
    }
}

struct CallRow: View {
    let title: String
    let detail: String
    let url: String
    let tint: Color
    let icon: String
    var body: some View {
        Link(destination: URL(string: url)!) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon).font(.title2).foregroundStyle(.white)
                    .frame(width: 44, height: 44).background(tint, in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline).foregroundStyle(Theme.ink)
                    Text(detail).font(.subheadline).foregroundStyle(Theme.muted)
                }
            }
            .padding(.vertical, 4)
        }
    }
}

struct NoticeView: View {
    @EnvironmentObject var state: AppState
    @State private var checks = [false, false, false, false]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(state.t("gateSubtitle")).font(.subheadline).foregroundStyle(Theme.muted)
                    Text(state.t("gateP1"))
                    Text(state.t("gateP2"))
                    Text(state.t("gateP3"))
                    ForEach(["gateLi1", "gateLi2", "gateLi3"], id: \.self) { k in
                        Label(state.t(k), systemImage: "info.circle")
                    }
                    NoteBox(title: state.t("gateEmergencyTitle"), text: state.t("gateEmergency"), tint: Theme.red)
                    ForEach(0..<4, id: \.self) { i in
                        Toggle(isOn: $checks[i]) { Text(state.t("gateC\(i + 1)")).font(.subheadline) }
                            .toggleStyle(CheckToggle())
                    }
                    Button {
                        state.acceptedNotice = true
                    } label: {
                        Text(state.t("gateButton")).font(.headline).frame(maxWidth: .infinity, minHeight: 34)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(checks.contains(false))
                }
                .padding()
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle(state.t("gateTitle"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { LanguageMenu() } }
        }
        .interactiveDismissDisabled()
    }
}

struct CheckToggle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .font(.title3).foregroundStyle(configuration.isOn ? Theme.blue : Theme.muted)
                configuration.label.foregroundStyle(Theme.ink)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.plain)
    }
}
