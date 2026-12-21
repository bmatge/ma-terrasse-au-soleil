import SwiftUI
import TerrasseKit

@main
struct AusoleilApp: App {
  @State private var model = AppModel()

  var body: some Scene {
    WindowGroup {
      RootView()
        .environment(model)
        .tint(model.theme.accent)
        .preferredColorScheme(.light)   // la palette n'a pas de déclinaison sombre
        .onOpenURL { model.open($0) }
    }
  }
}
