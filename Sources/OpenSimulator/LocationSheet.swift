import MapKit
import SimulatorCore
import SwiftUI

/// Picks the point for Features › Location › Custom Location, by its coordinates or on a map. The map
/// waits for a button, because MapKit keeps about 90 MB until the app quits once it has drawn one.
///
/// Show it as a sheet: in a window with a title bar, MapReader puts the point that bar's height too low.
struct LocationSheet: View {
    @State var latitude: String
    @State var longitude: String
    /// Called with nil when cancelled.
    let done: (Coordinate?) -> Void

    @State private var showsMap = false
    @State private var camera: MapCameraPosition = .automatic
    @State private var visible: MKCoordinateRegion?

    private var coordinate: Coordinate? { Coordinate(latitude: latitude, longitude: longitude) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Custom Location").font(.headline)
            if showsMap { map }
            Form {
                TextField("Latitude", text: $latitude, prompt: Text("-23.5505"))
                TextField("Longitude", text: $longitude, prompt: Text("-46.6333"))
            }
            Text("Latitude from -90 to 90, longitude from -180 to 180. Paste a pair such as “-23.5505, -46.6333” into either field to fill both.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                if !showsMap {
                    Button("Choose on Map…") { showsMap = true }
                }
                Spacer()
                Button("Cancel", role: .cancel) { done(nil) }
                    .keyboardShortcut(.cancelAction)
                Button("Set Location") { done(coordinate) }
                    .keyboardShortcut(.defaultAction)
                    .disabled(coordinate == nil)
            }
        }
        .padding(20)
        .frame(width: 460)
        .onAppear(perform: showCoordinate)
        .onChange(of: coordinate) { _, _ in showCoordinate() }
        .onChange(of: latitude) { old, text in split(text, from: old) }
        .onChange(of: longitude) { old, text in split(text, from: old) }
    }

    private var map: some View {
        MapReader { reader in
            Map(position: $camera) {
                if let coordinate { Marker("", coordinate: coordinate.mapPoint) }
            }
            .mapControls { MapZoomStepper() }
            .onMapCameraChange { visible = $0.region }
            // Simultaneous, so the map's own gestures don't keep the click.
            .simultaneousGesture(SpatialTapGesture().onEnded { click in
                guard let point = reader.convert(click.location, from: .local) else { return }
                latitude = Self.text(point.latitude)
                longitude = Self.text(point.longitude)
            })
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    /// Moves the map to a point that isn't in view. A clicked one always is, so the map stays put.
    private func showCoordinate() {
        guard let point = coordinate?.mapPoint else { return }
        if let visible,
           abs(point.latitude - visible.center.latitude) < visible.span.latitudeDelta / 2,
           abs(point.longitude - visible.center.longitude) < visible.span.longitudeDelta / 2 { return }
        camera = .region(MKCoordinateRegion(center: point, latitudinalMeters: 5000, longitudinalMeters: 5000))
    }

    /// Six decimals are about 10 cm.
    private static func text(_ degrees: Double) -> String {
        String((degrees * 1_000_000).rounded() / 1_000_000)
    }

    /// Only a pasted pair with decimal points is split. A typed one would be cut short at its first
    /// valid digit, and "-23,5505" is one number with a decimal comma.
    private func split(_ text: String, from old: String) {
        guard text.count > old.count + 1, text.contains("."), let pair = Coordinate(pair: text) else { return }
        latitude = String(pair.latitude)
        longitude = String(pair.longitude)
    }
}

private extension Coordinate {
    var mapPoint: CLLocationCoordinate2D { CLLocationCoordinate2D(latitude: latitude, longitude: longitude) }
}
