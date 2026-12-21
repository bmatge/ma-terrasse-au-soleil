import SwiftUI
import TerrasseKit

/// Présentation de première ouverture : quatre pages, la dernière propose d'autoriser la position.
struct OnboardingView: View {
  @Environment(AppModel.self) private var model
  /// `-onboardingPage 2` au lancement ouvre une page précise (captures d'écran).
  @State private var page = min(max(UserDefaults.standard.integer(forKey: "onboardingPage"), 0), 3)
  @State private var asking = false

  private struct Page {
    let icon: String
    let title: String
    let text: String
    let shade: Bool
  }

  private let pages = [
    Page(icon: "sun.max.fill", title: "ios.onboarding.p1.title", text: "ios.onboarding.p1.text", shade: false),
    Page(icon: "umbrella.fill", title: "ios.onboarding.p2.title", text: "ios.onboarding.p2.text", shade: true),
    Page(icon: "heart.fill", title: "ios.onboarding.p3.title", text: "ios.onboarding.p3.text", shade: false),
    Page(icon: "location.fill", title: "ios.onboarding.p4.title", text: "ios.onboarding.p4.text", shade: false),
  ]

  private var isLast: Bool { page == pages.count - 1 }
  private var palette: ThemePalette { pages[page].shade ? Theme.shade : Theme.sun }

  var body: some View {
    ZStack {
      palette.gradient.ignoresSafeArea()
      RadialGradient(colors: [palette.badge.opacity(0.5), .clear], center: .top, startRadius: 0, endRadius: 420)
        .ignoresSafeArea()
      VStack(spacing: 0) {
        HStack {
          Spacer()
          Button(t("ios.onboarding.skip")) { model.finishOnboarding() }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white.opacity(0.9))
            .frame(minHeight: 44)
            .opacity(isLast ? 0 : 1)
            .disabled(isLast)
        }
        .padding(.horizontal, 24)
        TabView(selection: $page) {
          ForEach(pages.indices, id: \.self) { index in
            pageView(pages[index], active: page == index).tag(index)
          }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        dots
        buttons.padding(.horizontal, 24).padding(.top, 24).padding(.bottom, 16)
      }
    }
    .foregroundStyle(.white)
    .animation(.easeInOut(duration: 0.35), value: page)
    .interactiveDismissDisabled()
  }

  private func pageView(_ page: Page, active: Bool) -> some View {
    VStack(spacing: 28) {
      Spacer()
      ZStack {
        Circle().fill(.white.opacity(0.12)).frame(width: 220, height: 220)
        Circle().fill(.white.opacity(0.16)).frame(width: 160, height: 160)
        Image(systemName: page.icon)
          .font(.system(size: 76))
          .symbolRenderingMode(.hierarchical)
          .symbolEffect(.bounce, value: active)
      }
      .accessibilityHidden(true)
      VStack(spacing: 12) {
        Text(t(page.title)).font(.title.bold()).multilineTextAlignment(.center)
        Text(t(page.text)).font(.body).multilineTextAlignment(.center).opacity(0.92)
      }
      .padding(.horizontal, 28)
      Spacer()
      Spacer()
    }
  }

  private var dots: some View {
    HStack(spacing: 8) {
      ForEach(pages.indices, id: \.self) { index in
        Capsule().fill(.white.opacity(index == page ? 1 : 0.4))
          .frame(width: index == page ? 22 : 8, height: 8)
      }
    }
    .accessibilityHidden(true)
  }

  private var buttons: some View {
    VStack(spacing: 6) {
      Button {
        if isLast { Task { await allowLocation() } } else { withAnimation { page += 1 } }
      } label: {
        Text(t(isLast ? "ios.onboarding.allowLocation" : "ios.onboarding.next"))
          .font(.headline)
          .foregroundStyle(palette.accentDark)
          .frame(maxWidth: .infinity).padding(.vertical, 16)
          .background(.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      }
      .buttonStyle(.plain)
      .disabled(asking)
      Button(t(isLast ? "ios.onboarding.later" : "ios.onboarding.skip")) { model.finishOnboarding() }
        .font(.subheadline.weight(.semibold))
        .frame(minHeight: 44)
        .opacity(isLast ? 0.9 : 0)
        .disabled(!isLast)
    }
  }

  /// Déclenche la demande d'autorisation du système ; l'app s'ouvre ensuite, quelle que soit la réponse.
  private func allowLocation() async {
    asking = true
    _ = try? await model.location.current()
    model.finishOnboarding()
  }
}
