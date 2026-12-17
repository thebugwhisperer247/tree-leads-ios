import SwiftUI
import MapKit
import UIKit

struct ContentView: View {
    @StateObject private var store = LeadStore()
    @StateObject private var location = LocationManager()

    @State private var camera: MapCameraPosition = .region(
        MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: Brand.homeLatitude,
                                                          longitude: Brand.homeLongitude),
                           latitudinalMeters: 6000, longitudinalMeters: 6000))

    @State private var searchText = ""
    @State private var satellite = false
    @State private var showList = false
    @State private var banner: String?

    // The lead being added right now.
    @State private var draftCoordinate: CLLocationCoordinate2D?
    @State private var draftToken = UUID()
    @State private var draftAddress = ""
    @State private var draftNotes = ""
    @State private var draftParts = ResolvedAddress.empty
    @State private var draftPhoto: UIImage?
    @State private var draftPrice = ""
    @State private var isLookingUp = false
    @State private var showAddSheet = false

    var body: some View {
        VStack(spacing: 0) {
            header
            ZStack(alignment: .top) {
                map
                searchBar
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                bannerView
            }
            .overlay(alignment: .bottomTrailing) { mapButtons }
            leadsBar
        }
        .background(Brand.charcoal)
        .ignoresSafeArea(edges: .bottom)
        .tint(Brand.green)
        .sheet(isPresented: $showAddSheet, onDismiss: clearDraft) {
            AddLeadSheet(address: $draftAddress,
                         notes: $draftNotes,
                         photo: $draftPhoto,
                         priceText: $draftPrice,
                         isLookingUp: isLookingUp,
                         onAdd: commit,
                         onCancel: { showAddSheet = false })
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showList) {
            LeadListSheet(store: store) { lead in
                withAnimation { camera = .region(region(around: lead.coordinate, meters: 300)) }
            }
        }
        .onChange(of: location.fix) { _, new in
            guard let new else { return }
            withAnimation { camera = .region(region(around: new.coordinate, meters: 400)) }
            show("Centered on your location.")
        }
        .onChange(of: location.message) { _, new in
            if let new { show(new) }
        }
    }

    // MARK: - Branded chrome

    private var header: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                Image("Wordmark")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 34)
                    .accessibilityLabel("Green Man Tree & Buckthorn Services")

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text("Lead Finder")
                        .font(Brand.font(13, .semibold))
                        .textCase(.uppercase)
                        .tracking(1.1)
                        .foregroundStyle(Brand.green)
                    Text(Brand.serviceArea)
                        .font(Brand.font(11, .regular))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Rectangle()
                .fill(Brand.green)
                .frame(height: 4)
        }
        .background(Brand.charcoal)
    }

    private var leadsBar: some View {
        Button {
            showList = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "list.bullet")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Brand.green)

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(store.leads.count) \(store.leads.count == 1 ? "Lead" : "Leads")")
                        .brandHeading(16)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(Brand.font(12, .regular))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }

                Spacer()

                Text("View")
                    .font(Brand.font(13, .semibold))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundStyle(Brand.charcoal)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Brand.green, in: Capsule())
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(Brand.charcoal)
    }

    private var subtitle: String {
        guard let newest = store.leads.first else {
            return "Tap a house on the map to log it"
        }
        return newest.address
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Brand.slate)
            TextField("Address, city, or ZIP", text: $searchText)
                .font(Brand.font(16, .regular))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit(runSearch)
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Brand.slate.opacity(0.6))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(.white, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Brand.green, lineWidth: 2))
        .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
    }

    private var mapButtons: some View {
        VStack(spacing: 10) {
            circleButton(satellite ? "map.fill" : "globe.americas.fill") {
                satellite.toggle()
            }
            circleButton("location.fill") {
                location.locate()
            }
        }
        .padding(.trailing, 14)
        .padding(.bottom, 14)
    }

    private func circleButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Brand.charcoal.opacity(0.92), in: Circle())
                .overlay(Circle().stroke(Brand.green, lineWidth: 2))
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
        }
    }

    @ViewBuilder
    private var bannerView: some View {
        if let banner {
            Text(banner)
                .font(Brand.font(13, .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Brand.charcoal.opacity(0.95), in: Capsule())
                .overlay(Capsule().stroke(Brand.green, lineWidth: 1.5))
                .padding(.top, 72)
                .transition(.opacity)
        }
    }

    // MARK: - Map

    private var map: some View {
        MapReader { proxy in
            Map(position: $camera) {
                ForEach(store.leads) { lead in
                    Marker(markerLabel(for: lead), systemImage: "tree.fill", coordinate: lead.coordinate)
                        .tint(Brand.leadRed)
                }
                if let draftCoordinate {
                    Marker("New lead", systemImage: "plus", coordinate: draftCoordinate)
                        .tint(Brand.charcoalLight)
                }
                UserAnnotation()
            }
            // Keep the "you are here" dot the conventional blue; the root tint
            // would otherwise turn it brand green and read as another lead pin.
            .tint(.blue)
            .mapStyle(satellite ? .hybrid(elevation: .flat) : .standard(elevation: .flat))
            .onTapGesture { point in
                guard let coordinate = proxy.convert(point, from: .local) else { return }
                beginEntry(at: coordinate)
            }
        }
    }

    private func markerLabel(for lead: Lead) -> String {
        lead.street.isEmpty ? lead.address : lead.street
    }

    // MARK: - Adding a lead

    private func beginEntry(at coordinate: CLLocationCoordinate2D) {
        let token = UUID()
        draftToken = token
        draftCoordinate = coordinate
        draftAddress = ""
        draftNotes = ""
        draftParts = .empty
        draftPhoto = nil
        draftPrice = ""
        isLookingUp = true
        showAddSheet = true

        Task {
            do {
                let resolved = try await Geocoding.reverse(coordinate)
                guard draftToken == token else { return }   // a newer tap won
                draftAddress = resolved.formatted
                draftParts = resolved
            } catch {
                guard draftToken == token else { return }
                show("Address lookup failed — type it in by hand.")
            }
            if draftToken == token { isLookingUp = false }
        }
    }

    private func commit() {
        guard let coordinate = draftCoordinate else { return }
        let address = draftAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty else { return }

        // Tolerate "$1,200", "1200.", stray spaces — he's typing one-handed.
        let cleanedPrice = draftPrice.filter { $0.isNumber || $0 == "." }
        let price = Double(cleanedPrice)

        var photoFileName: String?
        if let draftPhoto {
            do {
                photoFileName = try PhotoStore.save(draftPhoto)
            } catch {
                show("Photo could not be saved — the lead was still added.")
            }
        }

        store.add(Lead(address: address,
                       street: draftParts.street,
                       city: draftParts.city,
                       state: draftParts.state,
                       zip: draftParts.zip,
                       notes: draftNotes.trimmingCharacters(in: .whitespacesAndNewlines),
                       latitude: coordinate.latitude,
                       longitude: coordinate.longitude,
                       jobPrice: price,
                       photoFileName: photoFileName))

        showAddSheet = false
        show("Added to list.")
    }

    /// Runs on sheet dismissal, whether the user added, cancelled, or swiped down.
    private func clearDraft() {
        draftCoordinate = nil
        draftToken = UUID()
        draftPhoto = nil
        draftPrice = ""
        isLookingUp = false
    }

    // MARK: - Search

    private func runSearch() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query

        Task {
            do {
                let response = try await MKLocalSearch(request: request).start()
                guard !response.mapItems.isEmpty else {
                    show("No match for that.")
                    return
                }
                withAnimation { camera = .region(clamped(response.boundingRegion)) }
            } catch {
                show("Search failed — check your connection.")
            }
        }
    }

    // MARK: - Helpers

    private func region(around coordinate: CLLocationCoordinate2D,
                        meters: CLLocationDistance) -> MKCoordinateRegion {
        MKCoordinateRegion(center: coordinate, latitudinalMeters: meters, longitudinalMeters: meters)
    }

    /// A ZIP search can hand back a very wide region; keep it close enough to
    /// pick out individual houses.
    private func clamped(_ region: MKCoordinateRegion) -> MKCoordinateRegion {
        var result = region
        result.span.latitudeDelta = min(max(region.span.latitudeDelta, 0.002), 0.08)
        result.span.longitudeDelta = min(max(region.span.longitudeDelta, 0.002), 0.08)
        return result
    }

    private func show(_ message: String) {
        withAnimation { banner = message }
        Task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation { if banner == message { banner = nil } }
        }
    }
}
