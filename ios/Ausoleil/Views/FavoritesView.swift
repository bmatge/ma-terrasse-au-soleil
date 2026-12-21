import SwiftUI
import TerrasseKit

struct FavoritesView: View {
  @Environment(AppModel.self) private var model

  var body: some View {
    ScrollView {
      VStack(spacing: 12) {
        if model.favorites.isEmpty {
          FavoritesCallToAction().padding(.top, 40)
        } else {
          ForEach(model.favorites) { favorite in
            FavoriteRow(favorite: favorite)
              .contextMenu {
                Button(t("detail.removeFavorite"), systemImage: "heart.slash", role: .destructive) {
                  withAnimation { model.toggleFavorite(id: favorite.id, nom: favorite.nom, adresse: favorite.adresse) }
                }
              }
          }
        }
      }
      .padding(20)
    }
    .screenBackground()
    .navigationTitle(t("favorites.title"))
    .toolbar { ToolbarItem(placement: .topBarTrailing) { ModeToggle() } }
  }
}
