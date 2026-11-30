import Foundation

/// Writes a real .xlsx file with no third-party dependencies.
///
/// An .xlsx is just a ZIP of XML parts. There is no zip API in Foundation, so
/// `ZipArchive` below writes entries uncompressed (method 0) — Excel, Numbers,
/// and Google Sheets all accept stored entries.
enum XLSX {

    enum Cell {
        case text(String)
        case number(Double)
    }

    /// `columnWidths` is in character units, matching Excel's own measure.
    static func workbook(headers: [String],
                         rows: [[Cell]],
                         sheetName: String = "Sheet1",
                         columnWidths: [Double] = []) -> Data {
        var zip = ZipArchive()
        zip.add("[Content_Types].xml", contentTypes)
        zip.add("_rels/.rels", rootRels)
        zip.add("xl/workbook.xml", workbookXML(sheetName: sheetName))
        zip.add("xl/_rels/workbook.xml.rels", workbookRels)
        zip.add("xl/styles.xml", styles)
        zip.add("xl/worksheets/sheet1.xml",
                sheetXML(headers: headers, rows: rows, columnWidths: columnWidths))
        return zip.finalize()
    }

    // MARK: - Parts

    private static let header = #"<?xml version="1.0" encoding="UTF-8" standalone="yes"?>"#

    private static var contentTypes: String {
        header + """
        <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\
        <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\
        <Default Extension="xml" ContentType="application/xml"/>\
        <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>\
        <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>\
        <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>\
        </Types>
        """
    }

    private static var rootRels: String {
        header + """
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
        <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>\
        </Relationships>
        """
    }

    private static func workbookXML(sheetName: String) -> String {
        header + """
        <workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" \
        xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">\
        <sheets><sheet name="\(escape(sheetName))" sheetId="1" r:id="rId1"/></sheets>\
        </workbook>
        """
    }

    /// The styles relationship is load-bearing: without it Excel ignores
    /// styles.xml entirely, every `s="1"` becomes an invalid reference, and the
    /// file opens with a "repaired records" warning. Lenient readers don't care.
    private static var workbookRels: String {
        header + """
        <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
        <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>\
        <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>\
        </Relationships>
        """
    }

    /// Style 0 is plain, style 1 is bold — used for the header row.
    private static var styles: String {
        header + """
        <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">\
        <fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>\
        <font><b/><sz val="11"/><name val="Calibri"/></font></fonts>\
        <fills count="2"><fill><patternFill patternType="none"/></fill>\
        <fill><patternFill patternType="gray125"/></fill></fills>\
        <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>\
        <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>\
        <cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>\
        <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs>\
        <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>\
        </styleSheet>
        """
    }

    private static func sheetXML(headers: [String],
                                 rows: [[Cell]],
                                 columnWidths: [Double]) -> String {
        var xml = header
        xml += #"<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">"#

        if !columnWidths.isEmpty {
            xml += "<cols>"
            for (i, width) in columnWidths.enumerated() {
                xml += "<col min=\"\(i + 1)\" max=\"\(i + 1)\" width=\"\(width)\" customWidth=\"1\"/>"
            }
            xml += "</cols>"
        }

        xml += "<sheetData>"
        if !headers.isEmpty {
            xml += row(number: 1, cells: headers.map { Cell.text($0) }, style: 1)
        }
        for (i, cells) in rows.enumerated() {
            xml += row(number: i + (headers.isEmpty ? 1 : 2), cells: cells, style: 0)
        }
        xml += "</sheetData></worksheet>"
        return xml
    }

    private static func row(number: Int, cells: [Cell], style: Int) -> String {
        var xml = "<row r=\"\(number)\">"
        for (i, cell) in cells.enumerated() {
            let ref = "\(columnName(i))\(number)"
            let s = style == 0 ? "" : " s=\"\(style)\""
            switch cell {
            case .text(let value):
                // Inline strings keep us from needing a sharedStrings part.
                let clean = escape(value)
                if clean.isEmpty { continue }
                xml += "<c r=\"\(ref)\"\(s) t=\"inlineStr\"><is><t xml:space=\"preserve\">\(clean)</t></is></c>"
            case .number(let value):
                xml += "<c r=\"\(ref)\"\(s)><v>\(trim(value))</v></c>"
            }
        }
        xml += "</row>"
        return xml
    }

    // MARK: - Helpers

    /// 0 -> A, 25 -> Z, 26 -> AA
    static func columnName(_ index: Int) -> String {
        var n = index
        var name = ""
        repeat {
            name = String(UnicodeScalar(UInt8(65 + n % 26))) + name
            n = n / 26 - 1
        } while n >= 0
        return name
    }

    /// Escapes XML metacharacters and drops control characters Excel rejects.
    static func escape(_ s: String) -> String {
        var out = ""
        out.reserveCapacity(s.count)
        for ch in s.unicodeScalars {
            switch ch {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&apos;"
            case "\t", "\n", "\r": out.unicodeScalars.append(ch)
            default:
                if ch.value >= 0x20 { out.unicodeScalars.append(ch) }
            }
        }
        return out
    }

    /// Avoids writing "39.0" as "39.0" when a plain integer reads better.
    private static func trim(_ value: Double) -> String {
        if value == value.rounded() && abs(value) < 1e15 {
            return String(Int64(value))
        }
        return String(value)
    }
}

// MARK: - Minimal ZIP writer (store / no compression)

struct ZipArchive {
    private var payload = Data()
    private var central = Data()
    private var count: UInt16 = 0
    private let stamp = DOSTimestamp()

    mutating func add(_ name: String, _ contents: String) {
        add(name, Data(contents.utf8))
    }

    mutating func add(_ name: String, _ data: Data) {
        let nameBytes = Data(name.utf8)
        let crc = ZipArchive.crc32(data)
        let offset = UInt32(payload.count)
        let size = UInt32(data.count)

        // Local file header
        payload.le32(0x0403_4B50)
        payload.le16(20)                        // version needed
        payload.le16(0)                         // flags
        payload.le16(0)                         // method 0 = stored
        payload.le16(stamp.time)
        payload.le16(stamp.date)
        payload.le32(crc)
        payload.le32(size)                      // compressed size
        payload.le32(size)                      // uncompressed size
        payload.le16(UInt16(nameBytes.count))
        payload.le16(0)                         // extra length
        payload.append(nameBytes)
        payload.append(data)

        // Central directory entry
        central.le32(0x0201_4B50)
        central.le16(20)                        // version made by
        central.le16(20)                        // version needed
        central.le16(0)
        central.le16(0)
        central.le16(stamp.time)
        central.le16(stamp.date)
        central.le32(crc)
        central.le32(size)
        central.le32(size)
        central.le16(UInt16(nameBytes.count))
        central.le16(0)                         // extra
        central.le16(0)                         // comment
        central.le16(0)                         // disk number
        central.le16(0)                         // internal attributes
        central.le32(0)                         // external attributes
        central.le32(offset)
        central.append(nameBytes)

        count += 1
    }

    mutating func finalize() -> Data {
        var out = payload
        let centralOffset = UInt32(out.count)
        out.append(central)
        out.le32(0x0605_4B50)                   // end of central directory
        out.le16(0)                             // this disk
        out.le16(0)                             // disk with central directory
        out.le16(count)
        out.le16(count)
        out.le32(UInt32(central.count))
        out.le32(centralOffset)
        out.le16(0)                             // comment length
        return out
    }

    private static let crcTable: [UInt32] = (0..<256).map { i in
        var c = UInt32(i)
        for _ in 0..<8 {
            c = (c & 1) == 1 ? 0xEDB8_8320 ^ (c >> 1) : c >> 1
        }
        return c
    }

    static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFF_FFFF
        for byte in data {
            c = crcTable[Int((c ^ UInt32(byte)) & 0xFF)] ^ (c >> 8)
        }
        return c ^ 0xFFFF_FFFF
    }
}

private struct DOSTimestamp {
    let time: UInt16
    let date: UInt16

    init(_ moment: Date = Date()) {
        let c = Calendar(identifier: .gregorian).dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: moment)
        let year: Int = max(1980, c.year ?? 1980) - 1980
        let month: Int = c.month ?? 1
        let day: Int = c.day ?? 1
        let hour: Int = c.hour ?? 0
        let minute: Int = c.minute ?? 0
        let second: Int = (c.second ?? 0) / 2

        let packedDate: Int = (year << 9) | (month << 5) | day
        let packedTime: Int = (hour << 11) | (minute << 5) | second
        date = UInt16(packedDate)
        time = UInt16(packedTime)
    }
}

private extension Data {
    mutating func le16(_ value: UInt16) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
    }

    mutating func le32(_ value: UInt32) {
        append(UInt8(value & 0xFF))
        append(UInt8((value >> 8) & 0xFF))
        append(UInt8((value >> 16) & 0xFF))
        append(UInt8((value >> 24) & 0xFF))
    }
}
