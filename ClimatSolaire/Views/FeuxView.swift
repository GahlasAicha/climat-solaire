//
//  FeuxView.swift
//  ClimatSolaire
//
//  Created by tplocal on 14/12/2026.
//

import SwiftUI
import MapKit

struct FeuxView: View {
    @Environment(AppState.self) private var appState
    @State private var viewModel = FiresViewModel()
    @State private var mapPosition: MapCameraPosition = .automatic   // caméra de la carte, pilotée par l'état
    var onChoosePlace: () -> Void = {}

    /// Rayons proposés autour du lieu.
    enum Radius: Double, CaseIterable, Identifiable {
        case small = 25, medium = 50, large = 100
        var id: Double { rawValue }
        var label: String { "\(Int(rawValue)) km" }
    }

    /// Nombre maximal de points dessinés sur la carte (performances, §7).
    private let maxPointsOnMap = 2_000

    var body: some View {
        ScrollView {
            VStack(spacing: GaletMetrics.stackSpacing) {
                periodCard

                GaletStateView(state: viewModel.state.galet(hasPlace: appState.selectedPlace != nil),
                               onRetry: { search() },
                               onChoosePlace: onChoosePlace) { data in
                    VStack(spacing: GaletMetrics.stackSpacing) {
                        heroCard(data)
                        mapCard(data)
                        statsTiles(data)
                        warningCard
                        Text("Source : NASA FIRMS, capteur VIIRS (satellite Suomi NPP), données \(data.source.hasSuffix("NRT") ? "quasi temps réel (NRT)" : "d'archive (SP)").")
                            .font(.galetCaption).foregroundStyle(Galet.inkMuted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(GaletMetrics.screenPadding)
        }
        .refreshable { await viewModel.load(for: appState.selectedPlace) }   // tirer pour rafraîchir (chap. 10)
        .task(id: appState.selectedPlace) {
            await viewModel.load(for: appState.selectedPlace)
        }
    }

    private func search() {
        Task { await viewModel.load(for: appState.selectedPlace) }
    }

    // Choix de la période et du rayon

    private var periodCard: some View {
        @Bindable var vm = viewModel
        let radius = Binding<Radius>(
            get: { Radius(rawValue: vm.radiusKm) ?? .medium },
            set: { vm.radiusKm = $0.rawValue }
        )

        return VStack(alignment: .leading, spacing: 12) {
            Text("Période et zone").font(.galetHeadline).foregroundStyle(Galet.ink)

            HStack(spacing: 8) {
                quickButton("7 jours") { vm.startDate = daysAgo(6); vm.endDate = .now }
                quickButton("30 jours") { vm.startDate = daysAgo(29); vm.endDate = .now }
                quickButton("Été 2026") { vm.startDate = date(2026, 6, 1); vm.endDate = date(2026, 8, 31) }
            }

            DatePicker("Du", selection: $vm.startDate, in: ...vm.endDate, displayedComponents: .date)
            DatePicker("Au", selection: $vm.endDate, in: vm.startDate...Date.now, displayedComponents: .date)

            ClaySegmentedControl(options: Radius.allCases, selection: radius) { "Rayon \($0.label)" }

            if vm.dayCount > FiresViewModel.maxDays {
                Text("Choisissez au plus \(FiresViewModel.maxDays) jours (quota de l'API NASA FIRMS).")
                    .font(.galetCaption).foregroundStyle(Galet.danger)
            }

            Button("Rechercher les feux (\(vm.dayCount) jour\(vm.dayCount > 1 ? "s" : ""))") { search() }
                .buttonStyle(.clayAccent)
                .frame(maxWidth: .infinity)
                .disabled(vm.dayCount > FiresViewModel.maxDays)
        }
        .font(.galetBody)
        .foregroundStyle(Galet.ink)
        .tint(Galet.accent)
        .padding(16)
        .clay()
    }

    private func quickButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.galet(13, .heavy))
            .buttonStyle(ClayButtonStyle(radius: 20))
    }

    // Résultats

    /// Grande carte orange : le nombre de détections.
    private func heroCard(_ data: FireData) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(data.stats.count == 0 ? "Aucun feu détecté" : "\(data.stats.count.formatted(.number.locale(french))) détections")
                .font(.galet(40, .black)).foregroundStyle(Galet.fireInk)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text("dans un rayon de \(Int(viewModel.radiusKm)) km autour de \(appState.selectedPlace?.name ?? ""), du \(frDate(viewModel.startDate)) au \(frDate(viewModel.endDate)).")
                .font(.galetBody).foregroundStyle(Galet.fireInkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .padding(.trailing, 50)
        .accessibilityElement(children: .combine)   // VoiceOver lit la carte en une phrase
        .overlay(alignment: .topTrailing) { ClaySphere.fire(52).padding(16) }
        .clay(Galet.fire, radius: GaletMetrics.heroRadius, elevation: 1.2)
    }

    /// Carte : le lieu, le rectangle interrogé et un petit cercle par détection.
    private func mapCard(_ data: FireData) -> some View {
        let box = data.box
        let corners = [
            CLLocationCoordinate2D(latitude: box.north, longitude: box.west),
            CLLocationCoordinate2D(latitude: box.north, longitude: box.east),
            CLLocationCoordinate2D(latitude: box.south, longitude: box.east),
            CLLocationCoordinate2D(latitude: box.south, longitude: box.west),
            CLLocationCoordinate2D(latitude: box.north, longitude: box.west)
        ]
        let shown = data.detections.prefix(maxPointsOnMap)

        return VStack(alignment: .leading, spacing: 8) {
            Map(position: $mapPosition) {
                MapPolyline(coordinates: corners)
                    .stroke(Galet.ink.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                ForEach(Array(shown.enumerated()), id: \.offset) { item in
                    MapCircle(center: CLLocationCoordinate2D(latitude: item.element.latitude,
                                                             longitude: item.element.longitude),
                              radius: 375)                       // taille d'un pixel VIIRS (≈ 375 m)
                        .foregroundStyle(Color(hex: "EA580C").opacity(0.7))
                }
                if let place = appState.selectedPlace {
                    Marker(place.name, coordinate: place.coordinate).tint(Galet.accent)
                }
            }
            .mapControls { MapCompass(); MapScaleView() }
            .accessibilityLabel("Carte des détections")
            // Nouvelle zone : on ne recrée pas la carte, on recadre la caméra sur tout son contenu (chap. 11.9)
            .onChange(of: box.apiString) {
                withAnimation(.smooth) { mapPosition = .automatic }
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            if data.detections.count > maxPointsOnMap {
                Text("Pour rester fluide, la carte affiche les \(maxPointsOnMap) premières détections sur \(data.detections.count).")
                    .font(.galetCaption).foregroundStyle(Galet.inkMuted)
            }
        }
        .padding(12)
        .clay()
    }

    /// Informations utiles : jour le plus actif, feu le plus intense.
    private func statsTiles(_ data: FireData) -> some View {
        HStack(spacing: 12) {
            ClayStatTile(title: "Jour le plus actif",
                         value: data.stats.busiestDay.map { "\(isoToFrench($0.date)) (\($0.count))" } ?? "—")
            ClayStatTile(title: "Feu le plus intense",
                         value: data.stats.maxFRP.map { "\(Int($0.rounded())) MW" } ?? "—")
        }
    }

    /// Le sujet demande de préciser qu'une détection n'est pas un incendie (§7).
    private var warningCard: some View {
        Label {
            Text("Une détection est un **pixel chaud** vu par satellite, pas un incendie : un même feu peut produire des dizaines de détections. L'intensité est la puissance radiative du feu (FRP), en mégawatts.")
                .font(.galetCaption).foregroundStyle(Galet.inkSoft)
        } icon: {
            Image(systemName: "info.circle.fill").foregroundStyle(Galet.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .clayWell(radius: 22)
    }
}

//  Dates affichage

private let french = Locale(identifier: "fr_FR")

private func frDate(_ date: Date) -> String {
    date.formatted(.dateTime.day().month(.twoDigits).year().locale(french))
}

/// "2026-07-14" → "14/07/2026"
private func isoToFrench(_ iso: String) -> String {
    let parts = iso.split(separator: "-")
    return parts.count == 3 ? "\(parts[2])/\(parts[1])/\(parts[0])" : iso
}

private func daysAgo(_ days: Int) -> Date {
    Calendar.current.date(byAdding: .day, value: -days, to: .now)!
}

private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
}

#Preview {
    FeuxView().environment(AppState())
}
