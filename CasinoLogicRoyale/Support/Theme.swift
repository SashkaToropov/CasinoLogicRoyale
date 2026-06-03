import SwiftUI

// Casino Logic Royale design tokens (extracted from Figma)
enum Theme {
    // Backgrounds
    static let bg = Color(hex: "050B1A")          // app base
    static let card = Color(hex: "0F172B").opacity(0.5)   // standard card
    static let cardSolid = Color(hex: "0F172B")
    static let statCard = Color(hex: "1D293D").opacity(0.5)
    static let chip = Color(hex: "1D293D")        // pill / chip background
    static let optionBg = Color(hex: "0F172B").opacity(0.4)
    static let navBar = Color(hex: "0F172B").opacity(0.95)

    // Strokes
    static let stroke = Color(hex: "1D293D")
    static let strokeLight = Color(hex: "314158")

    // Accents
    static let blue = Color(hex: "2B7FFF")
    static let blueBright = Color(hex: "155DFC")
    static let blueLight = Color(hex: "51A2FF")
    static let gold = Color(hex: "F0B100")
    static let goldBright = Color(hex: "FDC700")
    static let green = Color(hex: "00C950")
    static let red = Color(hex: "FB2C36")

    // Text
    static let textPrimary = Color(hex: "FFFFFF")
    static let textBright = Color(hex: "F1F5F9")
    static let textSoft = Color(hex: "E2E8F0")
    static let textMuted = Color(hex: "90A1B9")
    static let textDim = Color(hex: "62748E")
}

extension Font {
    // Inter mapped to system font with matching weights
    static func clr(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static func clrMono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}
