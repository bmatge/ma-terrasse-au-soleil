import SwiftUI
import TerrasseKit

struct AboutView: View {
  @Environment(AppModel.self) private var model
  @State private var name = ""
  @State private var email = ""
  @State private var message = ""
  @State private var sending = false
  @State private var outcome: Bool?

  private var canSend: Bool {
    !name.trimmingCharacters(in: .whitespaces).isEmpty && !message.trimmingCharacters(in: .whitespaces).isEmpty && !sending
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
        Text(t("contact.intro")).font(.footnote).foregroundStyle(model.theme.textSoft)
        TextField(t("contact.namePlaceholder"), text: $name).textContentType(.givenName)
        TextField(t("contact.emailPlaceholder"), text: $email)
          .textContentType(.emailAddress).keyboardType(.emailAddress).textInputAutocapitalization(.never)
        TextField(t("contact.messagePlaceholder"), text: $message, axis: .vertical).lineLimit(4...8)
        Button(t(sending ? "contact.sending" : "contact.send")) { Task { await send() } }.disabled(!canSend)
        if let outcome {
          Text(t(outcome ? "contact.sent" : "contact.error"))
            .font(.footnote).foregroundStyle(outcome ? model.theme.accentDark : Theme.alertText)
        }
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

  private func send() async {
    sending = true
    defer { sending = false }
    do {
      try await model.api.sendContact(name: name, email: email, message: message)
      outcome = true
      message = ""
    } catch {
      outcome = false
    }
  }
}
