// Fichier généré par scripts/gen_shared.py à partir de shared/*.json.
// Ne pas modifier à la main : modifier shared/ puis relancer le script.
// swiftlint:disable all

import SwiftUI

public extension Color {
  init(hex: UInt32) {
    self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
              blue: Double(hex & 0xFF) / 255, opacity: 1)
  }
}

/// Couleurs d'un thème (soleil ou ombre), issues de shared/tokens.json.
public struct ThemePalette: Sendable {
  public let bg: Color
  public let bgCard: Color
  public let accent: Color
  public let accentLight: Color
  public let accentDark: Color
  public let text: Color
  public let textSoft: Color
  public let textMuted: Color
  public let border: Color
  public let badge: Color
  public let badgeText: Color
  public let gradientFrom: Color
  public let gradientTo: Color
  public let shadowColor: Color
  public let shadowOpacity: Double
  public var shadow: Color { shadowColor.opacity(shadowOpacity) }
  public var gradient: LinearGradient {
    LinearGradient(colors: [gradientFrom, gradientTo], startPoint: .topLeading, endPoint: .bottomTrailing)
  }
}

public enum Theme {
  public static let sun = ThemePalette(bg: Color(hex: 0xFFFBF2), bgCard: Color(hex: 0xFFFFFF), accent: Color(hex: 0xB45309), accentLight: Color(hex: 0xFEF3C7), accentDark: Color(hex: 0x92400E), text: Color(hex: 0x1C1917), textSoft: Color(hex: 0x57534E), textMuted: Color(hex: 0x78716C), border: Color(hex: 0xE7E0D5), badge: Color(hex: 0xFDE68A), badgeText: Color(hex: 0x78350F), gradientFrom: Color(hex: 0xB45309), gradientTo: Color(hex: 0x92400E), shadowColor: Color(hex: 0xB45309), shadowOpacity: 0.15)
  public static let shade = ThemePalette(bg: Color(hex: 0xF0F4F8), bgCard: Color(hex: 0xFFFFFF), accent: Color(hex: 0x2563EB), accentLight: Color(hex: 0xDBEAFE), accentDark: Color(hex: 0x1D4ED8), text: Color(hex: 0x1E293B), textSoft: Color(hex: 0x475569), textMuted: Color(hex: 0x64748B), border: Color(hex: 0xCBD5E1), badge: Color(hex: 0xBFDBFE), badgeText: Color(hex: 0x1E40AF), gradientFrom: Color(hex: 0x2563EB), gradientTo: Color(hex: 0x1D4ED8), shadowColor: Color(hex: 0x1D4ED8), shadowOpacity: 0.15)

  /// Couleur du texte d'un statut ; `icon` vaut "sun" ou "shade".
  public static let status: [String: (labelKey: String, color: Color, icon: String)] = [
    "soleil": ("status.soleil", Color(hex: 0x92400E), "sun"),
    "mitige": ("status.mitige", Color(hex: 0x78350F), "sun"),
    "couvert": ("status.couvert", Color(hex: 0x4B5563), "shade"),
    "ombre": ("status.ombre", Color(hex: 0x374151), "shade"),
    "ombre_batiment": ("status.ombre_batiment", Color(hex: 0x374151), "shade"),
    "nuit": ("status.nuit", Color(hex: 0x334155), "shade"),
  ]
  public static let statusBadgeSun = Color(hex: 0xFEF3C7)
  public static let statusBadgeShade = Color(hex: 0xF3F4F6)
  public static let uv: [String: Color] = [
    "low": Color(hex: 0x166534),
    "moderate": Color(hex: 0x854D0E),
    "high": Color(hex: 0x9A3412),
    "veryHigh": Color(hex: 0x991B1B),
  ]
  public static let alertBg = Color(hex: 0xFEE2E2)
  public static let alertBorder = Color(hex: 0xFECACA)
  public static let alertText = Color(hex: 0xDC2626)
  public static let alertIcon = Color(hex: 0xEF4444)
  public static let favorite = Color(hex: 0xEF4444)
}
