import SwiftUI

// MARK: - Outing Brand Theme (Orange & Dark Palette)
enum OutingTheme {
    // Brand Colors
    static let brandOrange = Color(red: 250 / 255, green: 114 / 255, blue: 76 / 255) // #FA724C
    static let brandOrangeLight = Color(red: 255 / 255, green: 140 / 255, blue: 105 / 255)
    static let brandDark = Color(red: 20 / 255, green: 20 / 255, blue: 22 / 255)
    static let charcoal = Color(red: 30 / 255, green: 30 / 255, blue: 34 / 255)
    
    // Semantic Colors (Adapts between Light and Dark mode)
    static var background: Color {
        Color(uiColor: .systemGroupedBackground)
    }
    
    static var cardBackground: Color {
        Color(uiColor: .secondarySystemGroupedBackground)
    }
    
    static var elevatedCard: Color {
        Color(uiColor: .tertiarySystemGroupedBackground)
    }
    
    static var primaryText: Color {
        Color(uiColor: .label)
    }
    
    static var secondaryText: Color {
        Color(uiColor: .secondaryLabel)
    }
    
    static var tertiaryText: Color {
        Color(uiColor: .tertiaryLabel)
    }
}

// MARK: - Custom Button Styles
struct PrimaryButtonStyle: ButtonStyle {
    var isFullWidth: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded, weight: .bold))
            .foregroundColor(.white)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, 24)
            .background(
                LinearGradient(
                    colors: [OutingTheme.brandOrange, OutingTheme.brandOrangeLight],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: OutingTheme.brandOrange.opacity(configuration.isPressed ? 0.2 : 0.35), radius: 10, y: 5)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var isFullWidth: Bool = true
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded, weight: .semibold))
            .foregroundColor(OutingTheme.primaryText)
            .frame(maxWidth: isFullWidth ? .infinity : nil)
            .padding(.vertical, 14)
            .padding(.horizontal, 20)
            .background(OutingTheme.elevatedCard)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Hex Color Extension
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            // An empty or malformed hex (e.g. a user with no avatar_color set yet) used to fall
            // through to solid black, which made every avatar without a photo look like a blank
            // black circle instead of showing its letter-initials fallback. Default to the brand
            // orange instead, so a missing/invalid color never reads as "broken".
            (a, r, g, b) = (255, 250, 114, 76) // #FA724C -- OutingTheme.brandOrange
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Status Badge
struct OutingBadge: View {
    let text: String
    var icon: String? = nil
    var color: Color = OutingTheme.brandOrange
    
    var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.caption2.bold())
            }
            Text(text)
                .font(.caption.bold())
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(color.opacity(0.15))
        .foregroundColor(color)
        .clipShape(Capsule())
    }
}

// MARK: - Shared person avatar (profile photo when set, otherwise initial letter)
/// Decoded profile photos, kept in memory so lists don't re-decode a large base64 string on every redraw.
enum AvatarImageCache {
    private static let cache = NSCache<NSString, UIImage>()
    
    static func image(fromBase64 base64: String?) -> UIImage? {
        guard let base64 = base64, !base64.isEmpty else { return nil }
        // Key includes the length and both ends of the string, so a changed photo is never served stale.
        let key = "\(base64.count)-\(base64.prefix(48))-\(base64.suffix(48))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let payload = base64.components(separatedBy: ",").last ?? base64
        guard let data = Data(base64Encoded: payload, options: .ignoreUnknownCharacters), let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }
}

/// One avatar used everywhere a person appears. If the person has set a profile photo it is shown; if not, their
/// initial on a colour. Photos are found from `imageBase64` when the caller already has it, otherwise by looking the
/// person up (you, then synced users by id, then by name).
struct PersonAvatar: View {
    var userId: String? = nil
    let name: String
    var size: CGFloat = 32
    var colorHex: String? = nil
    var imageBase64: String? = nil
    var borderColor: Color? = nil
    var borderWidth: CGFloat = 2
    var fontScale: CGFloat = 0.42
    
    /// "You" (used in some lists for the signed-in user) is shown as the real current user.
    private var shownName: String {
        if name.lowercased() == "you", let me = AuthManager.shared.currentUser { return me.fullName }
        return name
    }
    
    private var photo: UIImage? {
        if let given = AvatarImageCache.image(fromBase64: imageBase64) { return given }
        let lowered = shownName.lowercased()
        if let me = AuthManager.shared.currentUser {
            let isMeById = userId.map { !$0.isEmpty && $0 == me.id } ?? false
            let isMeByName = (userId ?? "").isEmpty && !lowered.isEmpty && lowered == me.fullName.lowercased()
            if (isMeById || isMeByName), let img = AvatarImageCache.image(fromBase64: me.profileImageBase64) { return img }
        }
        let users = NetworkManager.shared.registeredUsers
        if let uid = userId, !uid.isEmpty, let user = users.first(where: { $0.id == uid }) {
            return AvatarImageCache.image(fromBase64: user.profile_image_base64)
        }
        if let user = users.first(where: { $0.full_name.lowercased() == lowered }) {
            return AvatarImageCache.image(fromBase64: user.profile_image_base64)
        }
        return nil
    }
    
    private var fallbackColor: Color {
        let cleaned = (colorHex ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "# ")).lowercased()
        // Only trust a proper 6-digit colour that isn't black (an empty/invalid value used to render black).
        if cleaned.count == 6, cleaned.allSatisfy({ $0.isHexDigit }), cleaned != "000000" { return Color(hex: cleaned) }
        let palette: [Color] = [
            Color(red: 255/255, green: 100/255, blue: 51/255), .blue, .purple, .teal, .indigo, .pink, .orange
        ]
        return palette[stableHash(shownName) % palette.count]
    }
    
    var body: some View {
        ZStack {
            if let photo = photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(Circle())
            } else {
                Circle()
                    .fill(fallbackColor)
                    .frame(width: size, height: size)
                    .overlay(
                        Text(String(shownName.trimmingCharacters(in: .whitespaces).prefix(1)).uppercased())
                            .font(.system(size: size * fontScale, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                    )
            }
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(borderColor ?? .clear, lineWidth: borderColor == nil ? 0 : borderWidth))
    }
}
