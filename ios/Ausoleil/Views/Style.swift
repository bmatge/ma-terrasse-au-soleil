import SwiftUI
import TerrasseKit

/// Habillage commun : fonds, dégradés, boutons. Toutes les couleurs viennent de `Theme`.

/// Fond d'écran : la couleur du thème, réchauffée par un halo en haut.
struct ScreenBackground: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    ZStack(alignment: .top) {
      model.theme.bg
      RadialGradient(colors: [model.theme.badge.opacity(0.55), model.theme.bg.opacity(0)],
                     center: .topTrailing, startRadius: 0, endRadius: 380)
        .frame(height: 420)
    }
    .ignoresSafeArea()
    .animation(.easeInOut(duration: 0.35), value: model.mode)
  }
}

extension View {
  func screenBackground() -> some View { background(ScreenBackground()) }
}

/// Fond des blocs « héros » : dégradé du thème, halo lumineux et astre décoratif qui tourne lentement.
struct HeroBackground: View {
  var cornerRadius: CGFloat = 24
  @Environment(AppModel.self) private var model
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var turning = false

  var body: some View {
    let sun = model.mode == .sun
    ZStack(alignment: .topTrailing) {
      model.theme.gradient
      RadialGradient(colors: [model.theme.badge.opacity(0.45), .clear],
                     center: .topTrailing, startRadius: 0, endRadius: 220)
      Image(systemName: sun ? "sun.max.fill" : "cloud.fill")
        .font(.system(size: 150))
        .foregroundStyle(.white.opacity(0.14))
        .rotationEffect(.degrees(sun && turning ? 360 : 0))
        .offset(x: 46, y: -46)
        .accessibilityHidden(true)
    }
    .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    .shadow(color: model.theme.shadow.opacity(0.35), radius: 16, y: 8)
    .onAppear {
      guard !reduceMotion else { return }
      withAnimation(.linear(duration: 60).repeatForever(autoreverses: false)) { turning = true }
    }
  }
}

/// Bouton principal : dégradé du thème, s'enfonce légèrement à l'appui.
struct PrimaryButtonStyle: ButtonStyle {
  @Environment(AppModel.self) private var model
  @Environment(\.isEnabled) private var enabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(.white)
      .padding(.vertical, 14).padding(.horizontal, 16)
      .frame(maxWidth: .infinity)
      .background(model.theme.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      .shadow(color: model.theme.shadow.opacity(0.4), radius: 8, y: 4)
      .opacity(enabled ? 1 : 0.6)
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .animation(.spring(duration: 0.25), value: configuration.isPressed)
  }
}

/// Bouton secondaire : carte claire bordée, même gabarit que le principal.
struct SecondaryButtonStyle: ButtonStyle {
  @Environment(AppModel.self) private var model

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(model.theme.accentDark)
      .padding(.vertical, 14).padding(.horizontal, 16)
      .frame(maxWidth: .infinity)
      .background(model.theme.bgCard, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(model.theme.accent.opacity(0.3), lineWidth: 1.5))
      .scaleEffect(configuration.isPressed ? 0.96 : 1)
      .animation(.spring(duration: 0.25), value: configuration.isPressed)
  }
}

/// Pastille ronde d'un statut : soleil sur fond doré, sinon nuage ou parasol sur fond neutre.
struct StatusIcon: View {
  let status: SunStatus?
  var size: CGFloat = 42

  var body: some View {
    let sunny = status?.isSunny ?? false
    let icon: String = switch status {
    case .soleil: "sun.max.fill"
    case .mitige: "cloud.sun.fill"
    case .couvert: "cloud.fill"
    case .nuit: "moon.stars.fill"
    case .ombre, .ombre_batiment: "building.2.fill"
    case nil: "ellipsis"
    }
    Image(systemName: icon)
      .font(.system(size: size * 0.45))
      .symbolRenderingMode(.hierarchical)
      .foregroundStyle(sunny ? Theme.sun.accent : Theme.shade.textMuted)
      .frame(width: size, height: size)
      .background(sunny ? Theme.sun.badge.opacity(0.7) : Theme.statusBadgeShade, in: Circle())
      .accessibilityHidden(true)
  }
}

/// Titre de section en petites capitales.
struct SectionTitle: View {
  let text: String
  @Environment(AppModel.self) private var model

  var body: some View {
    Text(text.uppercased())
      .font(.caption.weight(.bold))
      .kerning(0.8)
      .foregroundStyle(model.theme.textSoft)
  }
}
