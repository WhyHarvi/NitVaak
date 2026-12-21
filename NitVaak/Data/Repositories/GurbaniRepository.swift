import Foundation

protocol GurbaniRepositoryProtocol: Sendable {
    func line(id: String) throws -> GurbaniLine?
    func shabad(id: String) throws -> GurbaniShabad?
    func shabadContaining(lineID: String) throws -> GurbaniShabad?
    /// Consecutive lines in scripture order, or none if there are more than `limit`.
    func lines(from startLineID: String, through endLineID: String, limit: Int) throws -> [GurbaniLine]
    func lines(onAng ang: Int) throws -> [GurbaniLine]
    func shabads(onAng ang: Int) throws -> [GurbaniShabad]
    func totalShabadCount() throws -> Int
    func shabad(at index: Int) throws -> GurbaniShabad?
}

final class GurbaniRepository: GurbaniRepositoryProtocol, @unchecked Sendable {
    static let primarySourceName = "Sri Guru Granth Sahib Ji"

    private let database: GurbaniDatabase
    private let sourceName: String

    init(database: GurbaniDatabase, sourceName: String = GurbaniRepository.primarySourceName) {
        self.database = database
        self.sourceName = sourceName
    }

    func line(id: String) throws -> GurbaniLine? {
        try lineRows(whereClause: "lines.id = ?", bindings: [.text(id)]).first
    }

    func shabad(id: String) throws -> GurbaniShabad? {
        let metadata = try database.query(
            """
            SELECT shabads.id, sections.name_english, writers.name_english, sources.name_english
            FROM shabads
            JOIN sections ON sections.id = shabads.section_id
            JOIN writers ON writers.id = shabads.writer_id
            JOIN sources ON sources.id = shabads.source_id
            WHERE shabads.id = ?
            LIMIT 1
            """,
            bindings: [.text(id)]
        ) { row -> (String, String?, String?, String) in
            guard let id = row.string(at: 0), let source = row.string(at: 3) else {
                throw GurbaniDatabaseError.invalidData("Incomplete Shabad metadata")
            }
            return (id, row.string(at: 1), row.string(at: 2), source)
        }.first

        guard let metadata else { return nil }
        let lines = try lineRows(whereClause: "lines.shabad_id = ?", bindings: [.text(id)])
        guard !lines.isEmpty else { throw GurbaniDatabaseError.invalidData("Shabad \(id) contains no lines") }
        return GurbaniShabad(
            id: metadata.0,
            lines: lines,
            ang: lines.first?.ang,
            section: metadata.1,
            writer: metadata.2,
            source: metadata.3
        )
    }

    func shabadContaining(lineID: String) throws -> GurbaniShabad? {
        guard let shabadID = try database.query(
            "SELECT shabad_id FROM lines WHERE id = ? LIMIT 1",
            bindings: [.text(lineID)],
            transform: { $0.string(at: 0) }
        ).first ?? nil else { return nil }
        return try shabad(id: shabadID)
    }

    func lines(from startLineID: String, through endLineID: String, limit: Int) throws -> [GurbaniLine] {
        guard let start = try line(id: startLineID), let end = try line(id: endLineID),
              start.order <= end.order, end.order - start.order < limit else { return [] }
        return try lineRows(
            whereClause: "lines.order_id BETWEEN ? AND ? AND sources.name_english = ?",
            bindings: [.integer(start.order), .integer(end.order), .text(sourceName)]
        )
    }

    func lines(onAng ang: Int) throws -> [GurbaniLine] {
        try lineRows(whereClause: "lines.source_page = ? AND sources.name_english = ?", bindings: [.integer(ang), .text(sourceName)])
    }

    func shabads(onAng ang: Int) throws -> [GurbaniShabad] {
        let ids = try database.query(
            """
            SELECT DISTINCT shabads.id, shabads.order_id
            FROM shabads
            JOIN lines ON lines.shabad_id = shabads.id
            JOIN sources ON sources.id = shabads.source_id
            WHERE lines.source_page = ? AND sources.name_english = ?
            ORDER BY shabads.order_id
            """,
            bindings: [.integer(ang), .text(sourceName)]
        ) { row in
            guard let id = row.string(at: 0) else { throw GurbaniDatabaseError.invalidData("Missing Shabad ID") }
            return id
        }
        return try ids.compactMap { try shabad(id: $0) }
    }

    func totalShabadCount() throws -> Int {
        let values = try database.query(
            "SELECT COUNT(*) FROM shabads JOIN sources ON sources.id = shabads.source_id WHERE sources.name_english = ?",
            bindings: [.text(sourceName)]
        ) { $0.integer(at: 0) }
        guard let count = values.first ?? nil else { throw GurbaniDatabaseError.invalidData("Missing Shabad count") }
        return count
    }

    func shabad(at index: Int) throws -> GurbaniShabad? {
        guard index >= 0 else { return nil }
        let id = try database.query(
            """
            SELECT shabads.id
            FROM shabads
            JOIN sources ON sources.id = shabads.source_id
            WHERE sources.name_english = ?
            ORDER BY shabads.order_id
            LIMIT 1 OFFSET ?
            """,
            bindings: [.text(sourceName), .integer(index)]
        ) { $0.string(at: 0) }.first ?? nil
        guard let id else { return nil }
        return try shabad(id: id)
    }

    private func lineRows(whereClause: String, bindings: [GurbaniDatabaseBinding]) throws -> [GurbaniLine] {
        try database.query(
            """
            SELECT lines.id, lines.gurmukhi, lines.source_page, lines.shabad_id, lines.order_id,
                   punjabi.translation, english.translation
            FROM lines
            JOIN shabads ON shabads.id = lines.shabad_id
            JOIN sources ON sources.id = shabads.source_id
            LEFT JOIN translations AS punjabi
              ON punjabi.line_id = lines.id AND punjabi.translation_source_id = 6
            LEFT JOIN translations AS english
              ON english.line_id = lines.id AND english.translation_source_id = 1
            WHERE \(whereClause)
            ORDER BY lines.order_id
            """,
            bindings: bindings
        ) { row in
            guard let id = row.string(at: 0),
                  let sourceText = row.string(at: 1),
                  let shabadID = row.string(at: 3),
                  let order = row.integer(at: 4) else {
                throw GurbaniDatabaseError.invalidData("Incomplete line row")
            }
            return GurbaniLine(
                id: id,
                gurmukhi: ShabadOSGurmukhiConverter.toUnicode(sourceText),
                sourceText: sourceText,
                ang: row.integer(at: 2),
                shabadID: shabadID,
                order: order,
                punjabiTranslation: row.string(at: 5),
                englishTranslation: row.string(at: 6)
            )
        }
    }
}
