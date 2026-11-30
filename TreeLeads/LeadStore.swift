import Foundation

/// Holds the lead list and mirrors it to a JSON file in Documents.
@MainActor
final class LeadStore: ObservableObject {
    @Published private(set) var leads: [Lead] = []

    private let fileURL: URL

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = documents.appendingPathComponent("leads.json")
        load()
    }

    func add(_ lead: Lead) {
        leads.insert(lead, at: 0)
        save()
    }

    func delete(at offsets: IndexSet) {
        for index in offsets {
            if let photo = leads[index].photoFileName { PhotoStore.delete(photo) }
        }
        leads.remove(atOffsets: offsets)
        save()
    }

    func removeAll() {
        leads.compactMap(\.photoFileName).forEach(PhotoStore.delete)
        leads.removeAll()
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            leads = try decoder.decode([Lead].self, from: data)
        } catch {
            print("TreeLeads: could not read \(fileURL.lastPathComponent) — \(error)")
        }
    }

    private func save() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = .prettyPrinted
        do {
            try encoder.encode(leads).write(to: fileURL, options: .atomic)
        } catch {
            print("TreeLeads: could not save leads — \(error)")
        }
    }
}
