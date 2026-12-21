import SwiftUI
import TerrasseKit

struct FavoritesView: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    Group {
      if model.favorites.isEmpty {
        ContentUnavailableView {
          Label(t("favorites.empty"), systemImage: "heart")
        } description: {
          Text(t("favorites.emptyHint"))
        } actions: {
          Button(t("favorites.explore")) { model.tab = .search }.buttonStyle(.borderedProminent)
        }
      } else {
        List {
          ForEach(model.favorites) { favorite in
            NavigationLink(value: Route.detail(id: favorite.id, date: ParisTime.isoDate(), hour: ParisTime.currentHourKey())) {
              VStack(alignment: .leading, spacing: 2) {
                Text(favorite.nom).font(.subheadline.weight(.semibold))
                if let adresse = favorite.adresse {
                  Text(adresse).font(.caption).foregroundStyle(model.theme.textMuted)
                }
              }
            }
            .swipeActions {
              Button(t("detail.removeFavorite"), systemImage: "heart.slash", role: .destructive) {
                model.toggleFavorite(id: favorite.id, nom: favorite.nom, adresse: favorite.adresse)
              }
            }
          }
        }
        .scrollContentBackground(.hidden)
      }
    }
    .background(model.theme.bg)
    .navigationTitle(t("favorites.title"))
  }
}
