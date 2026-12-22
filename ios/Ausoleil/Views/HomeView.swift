import SwiftUI
import TerrasseKit

struct HomeView: View {
  @Environment(AppModel.self) private var model
  /// `-demoStation Odéon` impose la station de départ (captures d'écran).
  @State private var stationIndex = SharedPlaces.kpiStations.firstIndex { $0.name == UserDefaults.standard.string(forKey: "demoStation") }
    ?? Int.random(in: 0..<SharedPlaces.kpiStations.count)
  @State private var counts: (sun: Int, shade: Int)?
  @State private var locating = false
  @State private var geoError: String?
  @State private var funFacts: [String] = []
  @State private var funIndex = 0

  private var station: (name: String, lat: Double, lon: Double) { SharedPlaces.kpiStations[stationIndex] }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        HStack {
          Text(t("app.title")).font(.system(.title2, design: .rounded, weight: .heavy)).foregroundStyle(model.theme.text)
            .lineLimit(1).minimumScaleFactor(0.7)
          Spacer()
          ModeToggle()
        }
        kpiCard
        Text(t(model.mode == .sun ? "home.subtitleSun" : "home.subtitleShade"))
          .font(.subheadline).foregroundStyle(model.theme.textSoft)
        actions
        if let geoError { ErrorBanner(message: geoError) }
        favorites
        if !funFacts.isEmpty { funFact }
        ShareLink(item: Rules.shareURL(terrasseID: nil), message: Text(t("app.tagline"))) {
          Label(t("home.share"), systemImage: "square.and.arrow.up")
        }
        .buttonStyle(SecondaryButtonStyle())
      }
      .padding(20)
    }
    .screenBackground()
    .toolbar(.hidden, for: .navigationBar)
    .task(id: stationIndex) { await loadCounts() }
    .task { loadFunFacts() }
  }

  private var kpiCard: some View {
    let count = counts.map { model.mode == .sun ? $0.sun : $0.shade }
    return VStack(spacing: 6) {
      HStack {
        stationButton("chevron.left", label: "common.previousStation", step: -1)
        Spacer()
        Label(station.name, systemImage: "tram.fill").font(.subheadline.weight(.semibold))
        Spacer()
        stationButton("chevron.right", label: "common.nextStation", step: 1)
      }
      Text(count.map(String.init) ?? "…")
        .font(.system(size: 72, weight: .heavy, design: .rounded))
        .contentTransition(.numericText())
      Text("\(t(count == 1 ? "home.terrasse_one" : "home.terrasse_other")) \(t(model.mode == .sun ? "home.terrasseSun" : "home.terrasseShade"))")
        .font(.headline)
      Text("\(t("home.at")) \(AppClock.hourKey) · \(t("home.rightNow"))")
        .font(.footnote).opacity(0.85)
    }
    .foregroundStyle(.white)
    .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 22)
    .frame(maxWidth: .infinity)
    .background(HeroBackground())
    .accessibilityElement(children: .combine)
  }

  private func stationButton(_ icon: String, label: String, step: Int) -> some View {
    Button {
      let n = SharedPlaces.kpiStations.count
      counts = nil
      stationIndex = (stationIndex + step + n) % n
    } label: {
      Image(systemName: icon).frame(width: 44, height: 44).contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(t(label))
  }

  private var actions: some View {
    HStack(spacing: 12) {
      Button {
        Task { await searchAroundMe() }
      } label: {
        Label(t(locating ? "home.locating" : "home.aroundMe"), systemImage: "location.fill")
      }
      .buttonStyle(PrimaryButtonStyle())
      .disabled(locating)
      Button {
        model.tab = .search
      } label: {
        Label(t("home.choosePlace"), systemImage: "mappin.and.ellipse")
      }
      .buttonStyle(SecondaryButtonStyle())
    }
  }

  @ViewBuilder
  private var favorites: some View {
    if model.favorites.isEmpty {
      FavoritesCallToAction()
    } else {
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          SectionTitle(text: t("home.myFavorites"))
          Spacer()
          Button(t("home.viewAll")) { model.tab = .favorites }.font(.footnote.weight(.semibold))
        }
        ForEach(model.favorites.prefix(3)) { FavoriteRow(favorite: $0) }
      }
    }
  }

  private var funFact: some View {
    Button {
      withAnimation { funIndex = (funIndex + 1) % funFacts.count }
    } label: {
      Card {
        VStack(alignment: .leading, spacing: 6) {
          Label(t("home.didYouKnow"), systemImage: "lightbulb.fill")
            .font(.footnote.weight(.bold)).foregroundStyle(model.theme.accentDark)
            .symbolEffect(.bounce, value: funIndex)
          Text(funFacts[funIndex % funFacts.count])
            .font(.subheadline).foregroundStyle(model.theme.text).multilineTextAlignment(.leading)
          Text(t("home.tapForAnother")).font(.caption2).foregroundStyle(model.theme.textMuted)
        }
      }
    }
    .buttonStyle(.plain)
  }

  private func loadCounts() async {
    let current = station
    let datetime = ParisTime.datetime(date: AppClock.today, hourKey: AppClock.hourKey)
    guard let response = try? await model.api.nearby(lat: current.lat, lon: current.lon, datetime: datetime, radius: 500),
          current.name == station.name else { return }
    let sunny = response.terrasses.filter { $0.status.isSunny }.count
    withAnimation { counts = (sunny, response.terrasses.count - sunny) }
  }

  private func searchAroundMe() async {
    locating = true
    geoError = nil
    defer { locating = false }
    do {
      let coordinate = try await model.location.current()
      model.homePath.append(.results(ResultsQuery(
        title: t("common.myPosition"), lat: coordinate.latitude, lon: coordinate.longitude,
        date: AppClock.today, hour: AppClock.hourKey, radius: SharedRules.defaultRadiusM)))
    } catch LocationError.denied {
      geoError = t("geo.denied")
    } catch {
      geoError = t("geo.unavailable")
    }
  }

  /// Anecdotes : mêmes fichiers que le web (`frontend/src/data/funFacts*.json`).
  private func loadFunFacts() {
    guard funFacts.isEmpty else { return }
    struct Fact: Decodable { let fact: String }
    let language = L10n.languageCode
    let url = Bundle.main.url(forResource: language == "fr" ? "funFacts" : "funFacts_\(language)", withExtension: "json")
      ?? Bundle.main.url(forResource: "funFacts", withExtension: "json")
    guard let url, let data = try? Data(contentsOf: url),
          let facts = try? JSONDecoder().decode([Fact].self, from: data), !facts.isEmpty else { return }
    funFacts = facts.map(\.fact)
    funIndex = Int.random(in: 0..<facts.count)
  }
}
