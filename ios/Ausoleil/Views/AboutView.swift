import SwiftUI
import TerrasseKit

struct AboutView: View {
  @Environment(AppModel.self) private var model
  private var supportURL: URL {
    URL(string: L10n.languageCode == "fr" ? "https://apps.matge.com/ausoleil/" : "https://apps.matge.com/en/ausoleil/")!
  }

  var body: some View {
    Form {
      Section(t("about.title")) {
        paragraph("about.conceptTitle", ["about.concept", "about.conceptPunchline"])
        paragraph("about.howTitle", ["about.how", "about.howData"])
        paragraph("about.whyParisTitle", ["about.whyParis"])
        paragraph("about.whyMissingTitle", ["about.whyMissing"])
      }
      Section(t("contact.title")) {
        Text(t("ios.contactIntro")).font(.footnote).foregroundStyle(model.theme.textSoft)
        Link(t("ios.contactLink"), destination: supportURL)
      }
      Section {
        Button(t("ios.replayIntro")) { model.showOnboarding = true }
        Link(t("ios.blogOpen"), destination: APIClient.siteURL.appendingPathComponent("blog"))
        Link(t("about.sourceCode"), destination: URL(string: "https://github.com/bmatge/ma-terrasse-au-soleil")!)
      } footer: {
        VStack(alignment: .leading, spacing: 4) {
          Text(t("about.techData"))
          Text(t("ios.weatherCredit"))
          Text(t("about.madeWith"))
        }
      }
    }
    .navigationTitle(t("nav.about"))
  }

  private func paragraph(_ title: String, _ bodies: [String]) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(t(title)).font(.subheadline.weight(.semibold))
      ForEach(bodies, id: \.self) { Text(t($0)).font(.footnote).foregroundStyle(model.theme.textSoft) }
    }
    .padding(.vertical, 4)
  }
}
