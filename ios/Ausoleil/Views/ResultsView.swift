import MapKit
import SwiftUI
import TerrasseKit

struct ResultsView: View {
  let query: ResultsQuery
  @Environment(AppModel.self) private var model
  @State private var hour: String
  @State private var radius: Int
  @State private var showMap = UserDefaults.standard.bool(forKey: "initialMap")   // `-initialMap YES` : captures d'écran
  @State private var category: PlaceCategory?
  @State private var response: NearbyResponse?
  @State private var loading = true
  @State private var failed = false
  @State private var outOfArea = false
  @State private var reload = 0
  @State private var selected: NearbyTerrasse?

  init(query: ResultsQuery) {
    self.query = query
    _hour = State(initialValue: query.hour)
    _radius = State(initialValue: query.radius)
  }

  private var results: [NearbyTerrasse] {
    Rules.sorted(response?.terrasses ?? [], mode: model.mode)
  }

  private var filtered: [NearbyTerrasse] {
    results.filter { category == nil || PlaceCategory(placeType: $0.place_type) == category }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 14) {
        if failed { ErrorBanner(message: t("results.serviceUnavailable")) { reload += 1 } }
        HourChips(hour: $hour)
        HStack {
          RadiusChips(radius: $radius)
          Spacer()
          Picker("", selection: $showMap) {
            Label(t("results.list"), systemImage: "list.bullet").tag(false)
            Label(t("results.map"), systemImage: "map").tag(true)
          }
          .pickerStyle(.segmented)
          .frame(width: 130)
        }
        if let meteo = response?.meteo { MeteoLine(meteo: meteo) }
        if loading && response == nil {
          ProgressView().frame(maxWidth: .infinity).padding(.top, 60)
        } else if results.isEmpty && !failed {
          empty
        } else {
          categories
          if showMap {
            ResultsMap(center: CLLocationCoordinate2D(latitude: query.lat, longitude: query.lon),
                       terrasses: filtered, selected: $selected)
              .frame(height: 460)
              .clipShape(RoundedRectangle(cornerRadius: 16))
          } else {
            LazyVStack(spacing: 12) {
              ForEach(filtered) { terrasse in
                Button { selected = terrasse } label: { TerrasseCard(terrasse: terrasse) }
                  .buttonStyle(.plain)
              }
            }
          }
        }
      }
      .padding(20)
    }
    .screenBackground()
    .navigationTitle(t(model.mode == .sun ? "results.sunTerraces" : "results.shadeTerraces"))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar { ToolbarItem(placement: .topBarTrailing) { ModeToggle() } }
    .navigationDestination(item: $selected) { terrasse in
      DetailView(terrasseID: terrasse.id, date: query.date, hour: hour)
    }
    .task(id: "\(hour)|\(radius)|\(reload)") { await load() }
  }

  private var categories: some View {
    let available = Rules.availableCategories(results)
    return Group {
      if available.count > 1 {
        ScrollView(.horizontal, showsIndicators: false) {
          HStack(spacing: 6) {
            Chip(label: t("results.all"), active: category == nil) { category = nil }
            ForEach(available, id: \.category) { item in
              Chip(label: "\(t(item.category.labelKey)) (\(item.count))", active: category == item.category) {
                category = category == item.category ? nil : item.category
              }
            }
          }
        }
      }
    }
  }

  private var empty: some View {
    VStack(spacing: 10) {
      Image(systemName: model.mode == .sun ? "cloud.rain" : "sun.max").font(.system(size: 44))
      Text(t(outOfArea || response?.terrasses.isEmpty == true ? "weather.noTerraces" : model.mode == .sun ? "results.noSunTerraces" : "results.noShadeTerraces"))
        .font(.headline)
      Text(t("results.tryAnother")).font(.subheadline).foregroundStyle(model.theme.textMuted)
    }
    .foregroundStyle(model.theme.textSoft)
    .multilineTextAlignment(.center)
    .frame(maxWidth: .infinity)
    .padding(.top, 50)
  }

  private func load() async {
    loading = true
    defer { loading = false }
    do {
      let result = try await model.api.nearby(
        lat: query.lat, lon: query.lon,
        datetime: ParisTime.datetime(date: query.date, hourKey: hour), radius: radius)
      guard !Task.isCancelled else { return }
      response = result
      outOfArea = false
      failed = false
    } catch APIError.http(422) {
      // Hors de la zone couverte (Paris et proche banlieue) : aucune terrasse.
      response = nil
      outOfArea = true
      failed = false
    } catch {
      if !Task.isCancelled { failed = true }
    }
  }
}

struct MeteoLine: View {
  let meteo: MeteoInfo
  @Environment(AppModel.self) private var model

  var body: some View {
    if !meteo.forecast_available {
      Label(t("weather.noForecast"), systemImage: "calendar.badge.exclamationmark")
        .font(.footnote).foregroundStyle(model.theme.textSoft)
    } else {
    HStack(spacing: 10) {
      Label(t(meteo.status == "couvert" ? "weather.overcast" : meteo.status == "mitige" ? "weather.partlyCloudy" : "weather.clearSky"),
            systemImage: meteo.status == "couvert" ? "cloud.fill" : meteo.status == "mitige" ? "cloud.sun.fill" : "sun.max.fill")
      if meteo.uv_index > 0 {
        Text("\(meteo.uv_index.formatted()) · \(t(UVLevel(index: meteo.uv_index).labelKey))")
          .foregroundStyle(Theme.uv[UVLevel(index: meteo.uv_index).level] ?? model.theme.textSoft)
      }
    }
    .font(.footnote)
    .foregroundStyle(model.theme.textSoft)
    }
  }
}

struct ResultsMap: View {
  let center: CLLocationCoordinate2D
  let terrasses: [NearbyTerrasse]
  @Binding var selected: NearbyTerrasse?
  @Environment(AppModel.self) private var model

  var body: some View {
    Map(initialPosition: .region(MKCoordinateRegion(center: center, latitudinalMeters: 700, longitudinalMeters: 700))) {
      Annotation(t("common.myPosition"), coordinate: center) {
        Circle().fill(.blue).frame(width: 12, height: 12).overlay(Circle().stroke(.white, lineWidth: 2))
      }
      .annotationTitles(.hidden)
      ForEach(terrasses) { terrasse in
        Annotation(terrasse.displayName, coordinate: CLLocationCoordinate2D(latitude: terrasse.lat, longitude: terrasse.lon)) {
          Button { selected = terrasse } label: {
            let match = model.mode.matches(terrasse.status)
            Image(systemName: terrasse.status.isSunny ? "sun.max.fill" : "umbrella.fill")
              .font(.caption)
              .foregroundStyle(.white)
              .frame(width: 30, height: 30)
              .background(match ? model.theme.accent : model.theme.textMuted, in: Circle())
              .overlay(Circle().stroke(.white, lineWidth: 2))
              .frame(width: 44, height: 44)
          }
          .accessibilityLabel("\(terrasse.displayName), \(t(Theme.status[terrasse.status.rawValue]?.labelKey ?? "status.ombre"))")
        }
      }
    }
    .mapStyle(.standard(pointsOfInterest: .excludingAll))
  }
}
