import SwiftUI
import TerrasseKit

struct SearchView: View {
  enum Kind: String, CaseIterable { case address, terrasse, metro }
  enum Suggestion: Identifiable {
    case terrasse(Terrasse), address(GeocodeResult), metro(String)
    var id: String {
      switch self {
      case .terrasse(let x): "t\(x.id)"
      case .address(let x): "a\(x.label)"
      case .metro(let x): "m\(x)"
      }
    }
  }

  @Environment(AppModel.self) private var model
  @State private var kind: Kind = .address
  @State private var query = ""
  @State private var suggestions: [Suggestion] = []
  @State private var searching = false
  @State private var selectedTerrasseID: Int?
  @State private var coordinates: (lat: Double, lon: Double)?
  /// Texte placé dans le champ par un choix (suggestion ou position) : tant que le champ
  /// le contient encore, le choix reste valable.
  @State private var chosenText: String?
  @State private var day = AppClock.now
  @State private var hour = AppClock.hourKey
  @State private var radius = SharedRules.defaultRadiusM
  @State private var locating = false
  @State private var geoError: String?
  @State private var path: Route?
  @FocusState private var focused: Bool

  private var canSearch: Bool { selectedTerrasseID != nil || coordinates != nil }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        HStack {
          Text(t("search.title")).font(.title2.bold()).foregroundStyle(model.theme.text)
          Spacer()
          ModeToggle()
        }
        Picker("", selection: $kind) {
          Text(t("search.address")).tag(Kind.address)
          Text(t("search.terrasse")).tag(Kind.terrasse)
          Text(t("search.metro")).tag(Kind.metro)
        }
        .pickerStyle(.segmented)
        field
        if focused || !suggestions.isEmpty { suggestionList }
        if let geoError { ErrorBanner(message: geoError) }
        section(t("search.date")) {
          HStack(spacing: 8) {
            Chip(label: t("search.today"), active: ParisTime.isoDate(day) == AppClock.today) { day = AppClock.now }
            Chip(label: t("search.tomorrow"), active: ParisTime.isoDate(day) == ParisTime.isoDate(Date().nextDay)) { day = Date().nextDay }
            DatePicker("", selection: $day, in: Date()..., displayedComponents: .date).labelsHidden()
          }
        }
        section(t("search.hour")) { HourChips(hour: $hour) }
        if selectedTerrasseID == nil {
          section(t("ios.radius")) { RadiusChips(radius: $radius) }
        }
        Button(action: submit) {
          Text(t(selectedTerrasseID != nil ? "search.viewTimeline" : model.mode == .sun ? "search.findSun" : "search.findShade"))
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(!canSearch)
      }
      .padding(20)
    }
    .scrollDismissesKeyboard(.interactively)
    .screenBackground()
    .toolbar(.hidden, for: .navigationBar)
    .navigationDestination(item: $path) { route in
      switch route {
      case .results(let query): ResultsView(query: query)
      case .detail(let id, let date, let hour): DetailView(terrasseID: id, date: date, hour: hour)
      }
    }
    .onChange(of: kind) { reset() }
    .task(id: "\(kind.rawValue)|\(query)") { await loadSuggestions() }
  }

  private var field: some View {
    HStack {
      Image(systemName: "magnifyingglass").foregroundStyle(model.theme.textMuted)
      TextField(t(kind == .address ? "search.placeholderAddress" : kind == .terrasse ? "search.placeholderTerrasse" : "search.placeholderMetro"), text: $query)
        .focused($focused)
        .autocorrectionDisabled()
        .submitLabel(.search)
        .onChange(of: query) {
          // Choisir une suggestion modifie aussi le champ : seule une vraie saisie annule le choix.
          guard query != chosenText else { return }
          chosenText = nil
          selectedTerrasseID = nil
          coordinates = nil
        }
      if searching { ProgressView() }
      Button {
        Task { await useMyPosition() }
      } label: {
        Image(systemName: locating ? "location.fill" : "location").frame(width: 44, height: 44)
      }
      .accessibilityLabel(t("common.myPosition"))
      .disabled(locating)
    }
    .padding(.leading, 14)
    .background(model.theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
    .overlay(RoundedRectangle(cornerRadius: 12).stroke(model.theme.border))
  }

  private var suggestionList: some View {
    VStack(spacing: 0) {
      ForEach(suggestions) { suggestion in
        Button { select(suggestion) } label: {
          HStack {
            switch suggestion {
            case .terrasse(let terrasse):
              VStack(alignment: .leading) {
                Text(terrasse.displayName).foregroundStyle(model.theme.text)
                if let adresse = terrasse.adresse { Text(adresse).font(.caption).foregroundStyle(model.theme.textMuted) }
              }
            case .address(let address): Label(address.label, systemImage: "mappin").foregroundStyle(model.theme.text)
            case .metro(let station): Label(station, systemImage: "tram.fill").foregroundStyle(model.theme.text)
            }
            Spacer()
          }
          .font(.subheadline)
          .padding(.horizontal, 14).padding(.vertical, 10)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        Divider()
      }
      if suggestions.isEmpty, query.count >= 3, !searching, !canSearch {
        Text(t("searchBar.noResults", ["query": query]))
          .font(.footnote).foregroundStyle(model.theme.textMuted).padding(12)
      }
    }
    .background(model.theme.bgCard, in: RoundedRectangle(cornerRadius: 12))
  }

  private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(title.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(model.theme.textSoft)
      content()
    }
  }

  private func reset() {
    chosenText = nil
    query = ""
    suggestions = []
    selectedTerrasseID = nil
    coordinates = nil
  }

  private func loadSuggestions() async {
    let text = query.trimmingCharacters(in: .whitespaces)
    if kind == .metro {
      let needle = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
      suggestions = canSearch ? [] : SharedPlaces.metroStations
        .filter { needle.isEmpty || $0.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).contains(needle) }
        .prefix(10).map(Suggestion.metro)
      return
    }
    guard !canSearch, text.count >= (kind == .address ? 3 : 2) else { suggestions = []; return }
    try? await Task.sleep(for: .milliseconds(300))   // attendre la fin de la frappe
    guard !Task.isCancelled else { return }
    searching = true
    defer { searching = false }
    if kind == .terrasse {
      let found = (try? await model.api.search(text)) ?? []
      if !Task.isCancelled { suggestions = found.map(Suggestion.terrasse) }
    } else {
      let found = (try? await model.api.geocode(text)) ?? []
      if !Task.isCancelled { suggestions = found.map(Suggestion.address) }
    }
  }

  private func select(_ suggestion: Suggestion) {
    focused = false
    switch suggestion {
    case .terrasse(let terrasse):
      chosenText = terrasse.displayName
      query = terrasse.displayName
      selectedTerrasseID = terrasse.id
    case .address(let address):
      chosenText = address.label
      query = address.label
      coordinates = (address.lat, address.lon)
    case .metro(let station):
      chosenText = station
      query = station
      Task {
        if let first = try? await model.api.geocode("métro \(station), Paris").first {
          coordinates = (first.lat, first.lon)
          suggestions = []
        }
      }
    }
    suggestions = []
  }

  private func useMyPosition() async {
    locating = true
    geoError = nil
    defer { locating = false }
    do {
      let coordinate = try await model.location.current()
      chosenText = t("common.myPosition")
      query = t("common.myPosition")
      coordinates = (coordinate.latitude, coordinate.longitude)
      suggestions = []
      focused = false
    } catch LocationError.denied {
      geoError = t("geo.deniedShort")
    } catch {
      geoError = t("geo.unavailableShort")
    }
  }

  private func submit() {
    focused = false
    let date = ParisTime.isoDate(day)
    if let id = selectedTerrasseID {
      path = .detail(id: id, date: date, hour: hour)
    } else if let coordinates {
      path = .results(ResultsQuery(title: query, lat: coordinates.lat, lon: coordinates.lon, date: date, hour: hour, radius: radius))
    }
  }
}

struct HourChips: View {
  @Binding var hour: String

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 6) {
          ForEach(SharedRules.hours, id: \.self) { value in
            Chip(label: value, active: hour == value) { hour = value }.id(value)
          }
        }
      }
      .onAppear { proxy.scrollTo(hour, anchor: .center) }
    }
  }
}

struct RadiusChips: View {
  @Binding var radius: Int

  var body: some View {
    HStack(spacing: 6) {
      ForEach([200, 500], id: \.self) { value in
        Chip(label: "\(value) m", active: radius == value) { radius = value }
      }
    }
  }
}
