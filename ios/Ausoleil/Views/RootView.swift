import SwiftUI
import TerrasseKit

struct RootView: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    @Bindable var model = model
    TabView(selection: $model.tab) {
      NavigationStack(path: $model.homePath) { HomeView().routeDestinations() }
        .tabItem { Label(t("nav.home"), systemImage: "house") }
        .tag(AppTab.home)
      NavigationStack { SearchView().routeDestinations() }
        .tabItem { Label(t("nav.search"), systemImage: "magnifyingglass") }
        .tag(AppTab.search)
      NavigationStack { FavoritesView().routeDestinations() }
        .tabItem { Label(t("nav.favorites"), systemImage: "heart") }
        .tag(AppTab.favorites)
      NavigationStack { AboutView() }
        .tabItem { Label(t("nav.about"), systemImage: "info.circle") }
        .tag(AppTab.about)
    }
    .sensoryFeedback(.selection, trigger: model.mode)
    .sensoryFeedback(.impact(weight: .light), trigger: model.favorites.count)
    .fullScreenCover(isPresented: $model.showOnboarding) {
      OnboardingView().environment(model)
    }
  }
}
