import SwiftUI
import TerrasseKit

struct HomeView: View {
  @Environment(AppModel.self) private var model
  @State private var stationIndex = Int.random(in: 0..<SharedPlaces.kpiStations.count)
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
          Text(t("app.title")).font(.title2.bold()).foregroundStyle(model.theme.text)
            .lineLimit(1).minimumScaleFactor(0.7)
          Spacer()
          ModeToggle()
        }
        kpiCard
        Text(t(model.mode == .sun ? "home.subtitleSun" : "home.subtitleShade"))
          .font(.subheadline).foregroundStyle(model.theme.textSoft)
        actions
        if let geoError { ErrorBanner(message: geoError) }
        if !model.favorites.isEmpty { favorites }
        if !funFacts.isEmpty { funFact }
        ShareLink(item: Rules.shareURL(terrasseID: nil), message: Text(t("app.tagline"))) {
          Label(t("home.share"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
      }
      .padding(20)
    }
    .background(model.theme.bg)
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
        .font(.system(size: 56, weight: .bold, design: .rounded))
        .contentTransition(.numericText())
      Text("\(t(count == 1 ? "home.terrasse_one" : "home.terrasse_other")) \(t(model.mode == .sun ? "home.terrasseSun" : "home.terrasseShade"))")
        .font(.headline)
      Text("\(t("home.at")) \(ParisTime.currentHourKey()) · \(t("home.rightNow"))")
        .font(.footnote).opacity(0.85)
    }
    .foregroundStyle(.white)
    .padding(20)
    .frame(maxWidth: .infinity)
    .background(model.theme.gradient, in: RoundedRectangle(cornerRadius: 20))
    .shadow(color: model.theme.shadow, radius: 10, y: 4)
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
          .frame(maxWidth: .infinity).padding(.vertical, 6)
      }
      .buttonStyle(.borderedProminent)
      .disabled(locating)
      Button {
        model.tab = .search
      } label: {
        Label(t("home.choosePlace"), systemImage: "mappin.and.ellipse")
          .frame(maxWidth: .infinity).padding(.vertical, 6)
      }
      .buttonStyle(.bordered)
    }
  }

  private var favorites: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Text(t("home.myFavorites")).font(.headline).foregroundStyle(model.theme.text)
        Spacer()
        Button(t("home.viewAll")) { model.tab = .favorites }.font(.footnote)
      }
      ForEach(model.favorites.prefix(3)) { favorite in
        NavigationLink(value: Route.detail(id: favorite.id, date: ParisTime.isoDate(), hour: ParisTime.currentHourKey())) {
          Card {
            VStack(alignment: .leading, spacing: 2) {
              Text(favorite.nom).font(.subheadline.weight(.semibold)).foregroundStyle(model.theme.text)
              if let adresse = favorite.adresse {
                Text(adresse).font(.caption).foregroundStyle(model.theme.textMuted)
              }
            }
          }
        }
        .buttonStyle(.plain)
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
            .font(.footnote.weight(.semibold)).foregroundStyle(model.theme.accentDark)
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
    let datetime = ParisTime.datetime(date: ParisTime.isoDate(), hourKey: ParisTime.currentHourKey())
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
        date: ParisTime.isoDate(), hour: ParisTime.currentHourKey(), radius: SharedRules.defaultRadiusM)))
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
