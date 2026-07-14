import SwiftUI

enum RelayTheme {
    static let ink = Color(red: 0.12, green: 0.13, blue: 0.12)
    static let paper = Color(red: 0.97, green: 0.95, blue: 0.90)
    static let accent = Color(red: 0.86, green: 0.39, blue: 0.25)
    static let leaf = Color(red: 0.25, green: 0.43, blue: 0.35)
    static let warning = Color(red: 0.75, green: 0.45, blue: 0.13)
    static let cardRadius: CGFloat = 18
}

struct RelayCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: RelayTheme.cardRadius, style: .continuous))
    }
}

extension View {
    func relayCard() -> some View {
        modifier(RelayCardModifier())
    }
}

