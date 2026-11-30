import SwiftUI
import CoreText

/// Colors, type, and copy lifted from thegreenmancompany.com so the tool looks
/// like it belongs to the business rather than like a generic map app.
enum Brand {

    // MARK: - Palette

    /// The signature green from the site's accent bar and headings.
    static let green = Color(red: 132 / 255, green: 180 / 255, blue: 60 / 255)
    /// A step darker, for pressed states and text on light backgrounds.
    static let greenDark = Color(red: 106 / 255, green: 146 / 255, blue: 44 / 255)
    /// The dark header/hero ground.
    static let charcoal = Color(red: 38 / 255, green: 41 / 255, blue: 43 / 255)
    static let charcoalLight = Color(red: 58 / 255, green: 62 / 255, blue: 64 / 255)
    /// Map pins only. Brand green disappears against parks and lawns, and red
    /// carries the right meaning for a dead tree.
    static let leadRed = Color(red: 198 / 255, green: 40 / 255, blue: 40 / 255)

    /// The site's body copy grey.
    static let slate = Color(red: 74 / 255, green: 78 / 255, blue: 87 / 255)

    static let serviceArea = "Waukesha, WI"

    /// Tappable standard notes, so the common cases don't need typing from the
    /// truck. "Other" is handled in the UI, not listed here.
    static let standardNotes = [
        "Dead Spruce(s)",
        "Tree touching roof",
        "Dead Tree",
    ]

    /// Where the map opens before we know anything better — the service area,
    /// not the middle of the country.
    static let homeLatitude = 43.0117
    static let homeLongitude = -88.2315

    // MARK: - Type

    /// The site sets everything in Jost; the four weights are bundled as static
    /// instances cut from the variable font.
    private static let registered: Bool = {
        var ok = true
        for name in ["Jost-Regular", "Jost-Medium", "Jost-SemiBold", "Jost-Bold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                print("Brand: \(name).ttf missing from bundle")
                ok = false
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                print("Brand: could not register \(name) — \(String(describing: error))")
                ok = false
            }
        }
        return ok
    }()

    static func font(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        _ = registered
        return .custom(weight.postScriptName, size: size)
    }

    enum Weight {
        case regular, medium, semibold, bold

        var postScriptName: String {
            switch self {
            case .regular: return "Jost-Regular"
            case .medium: return "Jost-Medium"
            case .semibold: return "Jost-SemiBold"
            case .bold: return "Jost-Bold"
            }
        }
    }
}

extension View {
    /// Headings on the site are bold, uppercase, and letter-spaced.
    func brandHeading(_ size: CGFloat) -> some View {
        font(Brand.font(size, .bold))
            .textCase(.uppercase)
            .tracking(0.8)
    }
}
