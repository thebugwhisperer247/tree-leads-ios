import Foundation

enum LeadExport {

    private static let headers = ["Address", "Street", "City", "State", "ZIP",
                                  "Notes", "Job Price", "Date Added", "Photo",
                                  "Latitude", "Longitude"]
    private static let widths: [Double] = [38, 24, 16, 8, 8, 30, 11, 12, 26, 11, 11]

    /// The workbook plus every photo it references, so one share drops the whole
    /// set into the same folder.
    struct Bundle {
        let workbook: URL
        let photos: [URL]
        var all: [URL] { [workbook] + photos }
    }

    /// Writes the list to a .xlsx in the temp directory and returns its URL,
    /// ready to hand to a share sheet.
    static func writeWorkbook(_ leads: [Lead]) throws -> Bundle {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none

        let rows: [[XLSX.Cell]] = leads.map { lead in
            [
                .text(lead.address),
                .text(lead.street),
                .text(lead.city),
                .text(lead.state),
                .text(lead.zip),
                .text(lead.notes),
                // A real number, so the column sums and sorts in Excel.
                // Blank rather than 0 when he didn't price it.
                lead.jobPrice.map { XLSX.Cell.number($0) } ?? .text(""),
                .text(formatter.string(from: lead.addedAt)),
                .text(lead.photoFileName ?? ""),
                .number(lead.latitude),
                .number(lead.longitude),
            ]
        }

        let data = XLSX.workbook(headers: headers, rows: rows,
                                 sheetName: "Leads", columnWidths: widths)

        // Local date, not UTC — otherwise an evening export is named for tomorrow
        // and disagrees with the Date Added column.
        let stamp = DateFormatter()
        stamp.dateFormat = "yyyy-MM-dd"
        let name = "tree-leads-\(stamp.string(from: Date())).xlsx"

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try data.write(to: url, options: .atomic)

        let photos = leads
            .compactMap(\.photoFileName)
            .map(PhotoStore.url(for:))
            .filter { FileManager.default.fileExists(atPath: $0.path) }

        return Bundle(workbook: url, photos: photos)
    }
}
