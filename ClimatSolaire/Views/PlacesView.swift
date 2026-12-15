//
//  PlacesView.swift
//  ClimatSolaire
//  choix du lieu et favoris : recherche , apuui sur la carte , gps favoirsi
//  Created by tplocal on 14/12/2026.
//

import SwiftUI
import MapKit

struct PlacesView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = PlacesViewModel()
    @State private var location = LocationManager()
    @State private var waitingForGPS = false
    @FocusState private var searchFocused: Bool   // vrai quand le clavier est ouvert sur le champ de recherche
    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 46.6, longitude: 2.4),
                           span: MKCoordinateSpan(latitudeDelta: 9, longitudeDelta: 9)))   // la France

    var body: some View {
        ScrollView {
            VStack(spacing: GaletMetrics.stackSpacing) {
                header
                searchBar
                searchResults
                gpsCard
                mapCard
                favoritesSection
                Text("Recherche : Nominatim, © OpenStreetMap contributors. Carte : Apple Plans.")
                    .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            }
            .padding(GaletMetrics.screenPadding)
        }
        .background(Galet.background)
        .scrollDismissesKeyboard(.interactively)   // faire défiler ferme le clavier
        .onAppear(perform: centerOnSelectedPlace)
        // Quand le GPS donne une position (après autorisation), on la choisit.
        .onChange(of: location.lastLocation) { _, newLocation in
            guard waitingForGPS, let newLocation else { return }
            waitingForGPS = false
            choose(Location(name: "Ma position",
                            latitude: newLocation.coordinate.latitude,
                            longitude: newLocation.coordinate.longitude))
        }
    }

    //  En-tête

    private var header: some View {
        HStack {
            Text("Lieux").font(.galetTitle).foregroundStyle(Galet.ink)
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark").frame(width: 20, height: 20)
            }
            .buttonStyle(ClayButtonStyle(radius: 27))
            .accessibilityLabel("Fermer")
        }
    }

    //  - 1. Recherche par texte

    private var searchBar: some View {
        @Bindable var vm = viewModel
        return HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Galet.inkMuted)
                TextField("Ville, adresse ou pays", text: $vm.query)
                    .font(.galet(16, .heavy))
                    .foregroundStyle(Galet.ink)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .focused($searchFocused)
                    .onSubmit {                                        // touche « Rechercher » du clavier
                        searchFocused = false                          // ferme le clavier
                        Task { await viewModel.search() }
                    }
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .clayWell(radius: 27)

            Button("Chercher") { Task { await viewModel.search() } }
                .buttonStyle(.clayAccent)
                .disabled(viewModel.isSearching)
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        if viewModel.isSearching {
            ProgressView().tint(Galet.accent).frame(maxWidth: .infinity).padding()
        } else if let message = viewModel.errorMessage {
            Text(message)
                .font(.galetBody).foregroundStyle(Galet.danger)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else if !viewModel.results.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(viewModel.results.count) lieu(x) trouvé(s), choisissez :")
                    .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                    .padding(.horizontal, 8)
                ForEach(viewModel.results) { result in
                    Button {
                        if let place = result.toPlace() { choose(place) }
                    } label: {
                        Text(result.displayName)
                            .font(.galetBody).foregroundStyle(Galet.ink)
                            .lineLimit(2).multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .padding(.horizontal, 8)
                    }
                }
            }
            .padding(10)
            .clay(radius: 26)
        }
    }

    // 2. Position de l'appareil (GPS)

    private var gpsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                if location.isAuthorized, let current = location.lastLocation {
                    choose(Location(name: "Ma position",
                                    latitude: current.coordinate.latitude,
                                    longitude: current.coordinate.longitude))
                } else {
                    waitingForGPS = true
                    location.requestPermissionIfNeeded()
                }
            } label: {
                Label("Utiliser ma position", systemImage: "location.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.clay)
            
            // Gestion du refus
            if location.authorization == .denied || location.authorization == .restricted {
                Text("Localisation refusée. Vous pouvez l'autoriser dans les Réglages, ou choisir un lieu par la recherche ou la carte.")
                    .font(.galetCaption).foregroundStyle(Galet.danger)
                Link("Ouvrir les Réglages",
                     destination: URL(string: UIApplication.openSettingsURLString)!)
                    .font(.galetCaption)
            } else if waitingForGPS {
                // Attente de la position, ou erreur du GPS
                if let error = location.lastError {
                    Text(error)
                        .font(.galetCaption).foregroundStyle(Galet.danger)
                } else {
                    Label("Recherche de votre position…", systemImage: "location.circle")
                        .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                }
            }
        }
    }

    //  3. Appui long sur la carte

    private var mapCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Ou faites un appui long sur la carte")
                .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            MapReader { proxy in
                Map(position: $camera) {
                    if let place = appState.selectedPlace {
                        Marker(place.name, coordinate: place.coordinate).tint(Galet.accent)
                    }
                }
                .mapControls { MapCompass(); MapScaleView() }
                .accessibilityLabel("Carte")
                .accessibilityHint("Appui long pour choisir ce point. Vous pouvez aussi chercher un lieu par son nom.")
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.5)
                        .sequenced(before: DragGesture(minimumDistance: 0))
                        .onEnded { value in
                            // Point touché à l'écran → coordonnées géographiques
                            if case .second(true, let drag?) = value,
                               let coordinate = proxy.convert(drag.location, from: .local) {
                                choose(Location(name: "Point (\(fr(coordinate.latitude)) ; \(fr(coordinate.longitude)))",
                                                latitude: coordinate.latitude,
                                                longitude: coordinate.longitude))
                            }
                        }
                )
            }
            .frame(height: 260)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .padding(12)
        .clay()
    }

    // 4. Favoris (ajout, suppression, persistés par AppState)

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Favoris").font(.galet(22, .black)).foregroundStyle(Galet.ink)
                Spacer()
                if let current = appState.selectedPlace {
                    Button(appState.isFavorite(current) ? "Retirer \(current.name)" : "+ Ajouter \(current.name)") {
                        appState.toggleFavorite(current)
                    }
                    .font(.galetCaption)
                    .foregroundStyle(Galet.accentText)
                    .lineLimit(1)
                }
            }

            if appState.favorites.isEmpty {
                Text("Aucun favori pour l'instant. Choisissez un lieu puis touchez « Ajouter ».")
                    .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            }

            ForEach(appState.favorites) { favorite in
                HStack(spacing: 12) {
                    ClaySphere.sun(30)
                    Button { choose(favorite) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(favorite.name).font(.galet(16, .black)).foregroundStyle(Galet.ink)
                            Text("\(fr(favorite.latitude))° N · \(fr(favorite.longitude))° E")
                                .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button { appState.removeFavorite(favorite) } label: {
                        Image(systemName: "trash").foregroundStyle(Galet.danger)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Supprimer \(favorite.name)")
                }
                .padding(.leading, 12)
                .padding(.vertical, 6)
                .clay(radius: 26, elevation: 0.8)
            }
        }
    }

    //  Actions

    /// Choisit un lieu : il devient le lieu partagé par les 4 écrans, et la feuille se ferme.
    private func choose(_ place: Location) {
        appState.selectedPlace = place
        dismiss()
    }

    /// À l'ouverture, centre la carte sur le lieu déjà choisi.
    private func centerOnSelectedPlace() {
        guard let place = appState.selectedPlace else { return }
        camera = .region(MKCoordinateRegion(center: place.coordinate,
                                            span: MKCoordinateSpan(latitudeDelta: 1.5, longitudeDelta: 1.5)))
    }
}

/// Coordonnée à la française
private func fr(_ value: Double) -> String {
    value.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "fr_FR")))
}

#Preview {
    PlacesView().environment(AppState())
}
