import MapKit
import SwiftUI
import TerrasseKit

struct DetailView: View {
  let terrasseID: Int
  @Environment(AppModel.self) private var model
  @Environment(\.openURL) private var openURL
  @State private var date: String
  @State private var hour: String
  @State private var timeline: TimelineResponse?
  @State private var failed = false
  @State private var reload = 0
  @State private var lookAround: MKLookAroundScene?
  @State private var posterURL: URL?
  @State private var posterLoading = false

  init(terrasseID: Int, date: String, hour: String) {
    self.terrasseID = terrasseID
    _date = State(initialValue: date)
    _hour = State(initialValue: hour)
  }

  var body: some View {
    ScrollView {
      if let timeline {
        content(timeline)
      } else if failed {
        ErrorBanner(message: t("results.serviceUnavailable")) { reload += 1 }.padding(20)
      } else {
        VStack(spacing: 12) {
          ProgressView()
          Text(t("detail.loadingTimeline")).font(.footnote).foregroundStyle(model.theme.textMuted)
        }
        .frame(maxWidth: .infinity).padding(.top, 80)
      }
    }
    .background(model.theme.bg)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) { ModeToggle() }
    }
    .task(id: "\(date)|\(reload)") { await load() }
  }

  @ViewBuilder
  private func content(_ timeline: TimelineResponse) -> some View {
    let terrasse = timeline.terrasse
    let hourly = Rules.hourly(timeline.slots)
    let slot = hourly[hour]
    VStack(alignment: .leading, spacing: 20) {
      header(terrasse, siblings: timeline.siblings)
      statusBanner(slot)
      bestWindow(timeline, slot: slot)
      SunMap(latitude: terrasse.lat, longitude: terrasse.lon, altitude: slot?.sun_altitude, azimuth: slot?.sun_azimuth)
        .frame(height: 220)
        .clipShape(RoundedRectangle(cornerRadius: 14))
      VStack(alignment: .leading, spacing: 10) {
        Text(t("detail.sunlight").uppercased()).font(.caption.weight(.semibold)).foregroundStyle(model.theme.textSoft)
        HourlyBar(hourly: hourly, hour: $hour)
      }
      dateSelector
      actions(terrasse)
      if let lookAround {
        VStack(alignment: .leading, spacing: 10) {
          Text(t("detail.streetView").uppercased()).font(.caption.weight(.semibold)).foregroundStyle(model.theme.textSoft)
          LookAroundPreview(initialScene: lookAround)
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
      }
    }
    .padding(20)
  }

  private func header(_ terrasse: Terrasse, siblings: [SiblingTerrasse]?) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(terrasse.displayName).font(.title2.bold())
      if let commercial = terrasse.nom_commercial, commercial != terrasse.nom {
        Text(terrasse.nom).font(.footnote).opacity(0.85)
      }
      if let adresse = terrasse.adresse { Text(adresse).font(.subheadline).opacity(0.9) }
      HStack(spacing: 10) {
        if let category = PlaceCategory(placeType: terrasse.place_type) { Text(t(category.labelKey)) }
        if terrasse.terrasse_count > 1 { Text(t("ios.terraceCount", ["count": String(terrasse.terrasse_count)])) }
        if let surface = terrasse.surface_m2, surface > 0 { Text("\(surface.formatted()) m²") }
      }
      .font(.footnote)
      HStack(spacing: 10) {
        if let phone = terrasse.phone, let url = URL(string: "tel:\(phone.filter { !$0.isWhitespace })") {
          roundButton("phone.fill", label: t("ios.call")) { openURL(url) }
        }
        if let website = terrasse.website, let url = URL(string: website) {
          roundButton("globe", label: t("detail.website")) { openURL(url) }
        }
        roundButton("arrow.triangle.turn.up.right.diamond.fill", label: t("detail.directions")) {
          var components = URLComponents(string: "https://maps.apple.com/")!
          components.queryItems = [
            URLQueryItem(name: "daddr", value: "\(terrasse.lat),\(terrasse.lon)"),
            URLQueryItem(name: "dirflg", value: "w"),
          ]
          if let url = components.url { openURL(url) }
        }
      }
    }
    .foregroundStyle(.white)
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(model.theme.gradient, in: RoundedRectangle(cornerRadius: 20))
  }

  private func roundButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: icon)
        .frame(width: 44, height: 44)
        .background(.white.opacity(0.18), in: Circle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(label)
  }

  private func statusBanner(_ slot: TimelineSlot?) -> some View {
    let good = slot.map { model.mode.matches($0.status) } ?? false
    let key = model.mode == .sun ? (good ? "detail.sunnyAt" : "detail.noSunAt") : (good ? "detail.shadedAt" : "detail.noShadeAt")
    return Label(t(key, ["time": hour]), systemImage: model.mode == .sun ? "sun.max.fill" : "umbrella.fill")
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(good ? model.theme.accentDark : Theme.alertText)
      .padding(14)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(good ? model.theme.accentLight : Theme.alertBg, in: RoundedRectangle(cornerRadius: 14))
  }

  private func bestWindow(_ timeline: TimelineResponse, slot: TimelineSlot?) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack {
        if let best = timeline.meilleur_creneau {
          Label("\(best.debut) – \(best.fin) · \(best.duree_minutes) min", systemImage: "sun.max.fill")
            .font(.subheadline.weight(.semibold)).foregroundStyle(Theme.sun.accentDark)
            .accessibilityLabel("\(t("detail.bestSlot")) : \(best.debut) – \(best.fin), \(best.duree_minutes) min")
        }
        Spacer()
        if let uv = slot?.uv_index, uv > 0 {
          let level = UVLevel(index: uv)
          Text("\(uv.formatted()) · \(t(level.labelKey))")
            .font(.caption.weight(.semibold)).foregroundStyle(Theme.uv[level.level] ?? Theme.sun.accentDark)
        }
      }
      Text(timeline.meteo_resume).font(.caption).foregroundStyle(Theme.sun.accent)
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Theme.sun.accentLight, in: RoundedRectangle(cornerRadius: 14))
    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.sun.badge))
  }

  private var dateSelector: some View {
    let today = ParisTime.isoDate(), tomorrow = ParisTime.isoDate(Date().nextDay)
    let picked = Binding<Date>(
      get: { ParisTime.instant(date: date, time: "12:00") ?? Date() },
      set: { date = ParisTime.isoDate($0) })
    return HStack(spacing: 8) {
      Chip(label: t("detail.today"), active: date == today) { date = today }
      Chip(label: t("detail.tomorrow"), active: date == tomorrow) { date = tomorrow }
      DatePicker(t("detail.pickDate"), selection: picked, displayedComponents: .date).labelsHidden()
    }
  }

  private func actions(_ terrasse: Terrasse) -> some View {
    VStack(spacing: 10) {
      HStack(spacing: 10) {
        let isFavorite = model.isFavorite(terrasse.id)
        Button {
          model.toggleFavorite(id: terrasse.id, nom: terrasse.nom, adresse: terrasse.adresse)
        } label: {
          Label(t(isFavorite ? "detail.removeFavorite" : "detail.addFavorite"), systemImage: isFavorite ? "heart.fill" : "heart")
            .frame(maxWidth: .infinity).padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .tint(isFavorite ? Theme.favorite : model.theme.accent)
        ShareLink(item: Rules.shareURL(terrasseID: terrasse.id),
                  message: Text(Rules.shareText(name: terrasse.displayName, address: terrasse.adresse, mode: model.mode))) {
          Label(t("detail.shareText"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity).padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
      }
      .font(.footnote.weight(.semibold))
      if let posterURL {
        ShareLink(item: posterURL) {
          Label(t("detail.shareButton"), systemImage: "photo").frame(maxWidth: .infinity).padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
      } else {
        Button {
          Task { await downloadPoster() }
        } label: {
          Label(t(posterLoading ? "detail.generatingPoster" : "detail.downloadPoster"), systemImage: "photo")
            .frame(maxWidth: .infinity).padding(.vertical, 4)
        }
        .buttonStyle(.bordered)
        .disabled(posterLoading)
      }
    }
  }

  private func load() async {
    do {
      let result = try await model.api.timeline(terrasseID: terrasseID, date: date)
      guard !Task.isCancelled else { return }
      timeline = result
      failed = false
      if lookAround == nil {
        let request = MKLookAroundSceneRequest(coordinate: CLLocationCoordinate2D(latitude: result.terrasse.lat, longitude: result.terrasse.lon))
        lookAround = try? await request.scene
      }
    } catch {
      if !Task.isCancelled { failed = timeline == nil }
    }
  }

  /// L'affiche est produite par le serveur ; on la range dans un fichier temporaire pour la partager.
  private func downloadPoster() async {
    posterLoading = true
    defer { posterLoading = false }
    guard let data = try? await model.api.poster(terrasseID: terrasseID) else { return }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("ausoleil-\(terrasseID).png")
    if (try? data.write(to: url)) != nil { posterURL = url }
  }
}

/// Une case par heure pleine ; on fait glisser le doigt pour changer d'heure.
struct HourlyBar: View {
  let hourly: [String: TimelineSlot]
  @Binding var hour: String
  @Environment(AppModel.self) private var model

  var body: some View {
    let hours = SharedRules.hours
    GeometryReader { geometry in
      HStack(spacing: 4) {
        ForEach(hours, id: \.self) { value in
          let good = hourly[value].map { model.mode.matches($0.status) } ?? false
          let selected = value == hour
          VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 6)
              .fill(selected ? (good ? model.theme.accent : Theme.alertIcon) : (good ? model.theme.accentLight : model.theme.border))
              .overlay {
                Image(systemName: (hourly[value]?.status.isSunny ?? false) ? "sun.max.fill" : "cloud.fill")
                  .font(.system(size: 10))
                  .foregroundStyle(selected ? .white : good ? model.theme.accentDark : model.theme.textMuted)
              }
              .frame(height: 34)
            Text("\(value.prefix(2))h")
              .font(.system(size: 10, weight: selected ? .bold : .regular))
              .foregroundStyle(selected ? model.theme.accent : model.theme.textMuted)
          }
        }
      }
      .contentShape(Rectangle())
      .gesture(DragGesture(minimumDistance: 0).onChanged { value in
        let index = Int(value.location.x / geometry.size.width * CGFloat(hours.count))
        hour = hours[min(max(index, 0), hours.count - 1)]
      })
    }
    .frame(height: 54)
    .accessibilityElement()
    .accessibilityLabel(t("search.hour"))
    .accessibilityValue(hour)
    .accessibilityAdjustableAction { direction in
      guard let index = hours.firstIndex(of: hour) else { return }
      let next = direction == .increment ? index + 1 : index - 1
      if hours.indices.contains(next) { hour = hours[next] }
    }
  }
}

/// Carte 3D orientée comme sur le web : le soleil dans le dos, on regarde les façades éclairées.
struct SunMap: View {
  let latitude: Double
  let longitude: Double
  let altitude: Double?
  let azimuth: Double?
  @Environment(AppModel.self) private var model

  private var center: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
  private var sunUp: Bool { (altitude ?? 0) > 0 && azimuth != nil }

  private var camera: MapCamera {
    guard sunUp, let altitude, let azimuth else {
      return MapCamera(centerCoordinate: center, distance: 420, heading: 0, pitch: 50)
    }
    return MapCamera(centerCoordinate: center, distance: 420,
                     heading: (azimuth + 180).truncatingRemainder(dividingBy: 360), pitch: min(70, max(15, 90 - altitude)))
  }

  var body: some View {
    Map(position: .constant(.camera(camera)), interactionModes: []) {
      Annotation("", coordinate: center) {
        Circle().fill(Theme.sun.accent).frame(width: 12, height: 12).overlay(Circle().stroke(.white, lineWidth: 2))
      }
      if sunUp, let azimuth {
        let end = Rules.destination(latitude: latitude, longitude: longitude, bearing: azimuth, distance: 120)
        MapPolyline(coordinates: [center, CLLocationCoordinate2D(latitude: end.latitude, longitude: end.longitude)])
          .stroke(Theme.sun.accent, style: StrokeStyle(lineWidth: 3, dash: [6, 6]))
        Annotation("", coordinate: CLLocationCoordinate2D(latitude: end.latitude, longitude: end.longitude)) {
          Image(systemName: "sun.max.fill").foregroundStyle(.yellow).shadow(radius: 2)
        }
      }
    }
    .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .excludingAll))
    .overlay(alignment: .topLeading) {
      Group {
        if sunUp, let altitude {
          Label("\(Int(altitude.rounded()))°", systemImage: "sun.max.fill")
        } else {
          Label(t("status.nuit"), systemImage: "moon.fill")
        }
      }
      .font(.caption)
      .padding(.horizontal, 10).padding(.vertical, 5)
      .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
      .padding(8)
    }
    .accessibilityHidden(true)
  }
}
