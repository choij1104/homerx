import SwiftUI

/// HomeRx look: a home medicine cabinet. Warm paper, black Drug Facts rules, pharmacy-blue actions.
enum Theme {
    static let paper = Color("Paper")
    static let card = Color("Card")
    static let ink = Color("Ink")
    static let muted = Color("Muted")
    static let blue = Color("RxBlue")
    static let amber = Color("Amber")
    static let red = Color("AlertRed")
    static let rule = Color("Ink")
}

struct FactsRule: View {
    var thick: CGFloat = 1
    var body: some View {
        Rectangle().fill(Theme.rule).frame(height: thick)
    }
}

struct ChipButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(selected ? .bold : .regular))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(selected ? Theme.blue : Theme.card, in: Capsule())
                .foregroundStyle(selected ? Color.white : Theme.ink)
                .overlay(Capsule().stroke(selected ? Theme.blue : Theme.muted.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct NoteBox: View {
    let title: String
    let text: String
    var tint: Color = Theme.blue
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline).foregroundStyle(tint)
            Text(text).font(.body).foregroundStyle(Theme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2).fill(tint).frame(width: 4).padding(.vertical, 8)
        }
    }
}

extension View {
    func paperBackground() -> some View {
        self.scrollContentBackground(.hidden).background(Theme.paper.ignoresSafeArea())
    }
}
