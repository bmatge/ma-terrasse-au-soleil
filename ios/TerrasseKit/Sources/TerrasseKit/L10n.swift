import Foundation

/// Textes de l'app : mêmes clés que le web (`frontend/src/i18n/locales`), plus les
/// clés `ios.*` de `shared/strings.ios.json`. Les variables s'écrivent `{{nom}}`, comme côté web.
public enum L10n {
  public static let supportedLanguages = ["fr", "en", "es", "de", "ja", "zh"]

  /// Langue retenue parmi celles de l'app, sur deux lettres (`zh` pour le chinois simplifié).
  public static var languageCode: String {
    let preferred = Bundle.module.preferredLocalizations.first ?? "fr"
    let code = String(preferred.prefix(2))
    return supportedLanguages.contains(code) ? code : "fr"
  }

  public static func t(_ key: String, _ variables: [String: String] = [:], bundle: Bundle? = nil) -> String {
    var text = (bundle ?? .module).localizedString(forKey: key, value: nil, table: nil)
    for (name, value) in variables {
      text = text.replacingOccurrences(of: "{{\(name)}}", with: value)
    }
    return text
  }

  /// Bundle d'une langue précise (tests, aperçus).
  public static func bundle(for language: String) -> Bundle? {
    let lproj = language == "zh" ? "zh-Hans" : language
    if let path = Bundle.module.path(forResource: lproj, ofType: "lproj") { return Bundle(path: path) }
    // Selon sa version, SwiftPM écrit le dossier en minuscules (`zh-hans.lproj`) : on le cherche sans tenir compte de la casse.
    let folders = (try? FileManager.default.contentsOfDirectory(at: Bundle.module.resourceURL ?? Bundle.module.bundleURL,
                                                                 includingPropertiesForKeys: nil)) ?? []
    return folders.first { $0.pathExtension == "lproj" && $0.deletingPathExtension().lastPathComponent.lowercased() == lproj.lowercased() }
      .flatMap { Bundle(url: $0) }
  }
}
