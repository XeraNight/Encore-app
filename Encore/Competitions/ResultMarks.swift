import Foundation

// MARK: - The marks of one result
/// What a list of results leaves out because it is nine tenths of its bytes: the mark of every published judge, round
/// by round, and the judges themselves. Both are empty for a result whose stored JSON cannot be read: it is kept like
/// that so it is not asked for again, and the update reads that competition's marks anew.
nonisolated struct ResultMarks: Codable, Equatable, Sendable {
    let rounds: [KSISRound]
    let judges: [KSISJudge]

    init(rounds: [KSISRound], judges: [KSISJudge]) {
        self.rounds = rounds
        self.judges = judges
    }

    /// As lenient as `CompetitionResult`: marks of an older shape or a hand edit give none, never a failure.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rounds = (try? container.decodeIfPresent([KSISRound].self, forKey: .rounds)) ?? []
        judges = (try? container.decodeIfPresent([KSISJudge].self, forKey: .judges)) ?? []
    }

    /// The answer to `select id, rounds, judges`, by the result's id. A row that cannot be read at all is left out.
    static func decodeRows(_ data: Data) throws -> [UUID: ResultMarks] {
        let rows = try JSONDecoder().decode(LossyList<Row>.self, from: data).elements
        return Dictionary(rows.map { ($0.id, $0.marks) }, uniquingKeysWith: { first, _ in first })
    }

    private struct Row: Decodable {
        let id: UUID
        let marks: ResultMarks

        enum CodingKeys: String, CodingKey { case id }

        init(from decoder: Decoder) throws {
            id = try decoder.container(keyedBy: CodingKeys.self).decode(UUID.self, forKey: .id)
            marks = try ResultMarks(from: decoder)
        }
    }
}

// MARK: - Kept on the iPhone
/// The marks of the user's own results, by the result's id, so a reload of the list never downloads them again. It is
/// kept in a file, so the marks also show after a start without internet.
nonisolated struct ResultMarksCache: Equatable, Sendable {
    private var byId: [String: ResultMarks] = [:]

    init() {}

    /// As kept in its file. One that cannot be read gives an empty cache: the marks are downloaded again.
    init(stored: Data?) {
        byId = stored.flatMap { try? JSONDecoder().decode([String: ResultMarks].self, from: $0) } ?? [:]
    }

    var stored: Data? { try? JSONEncoder().encode(byId) }

    private static func key(_ id: UUID) -> String { id.uuidString.lowercased() }

    /// The results of a fresh answer (the server's list, or a copy kept by an older version) with their marks.
    /// Marks that came inside a result are kept; those of a result that is gone or has none any more are let go; a
    /// result that has some and is not here yet comes back without them, for the caller to download.
    /// `changed` says the file no longer matches.
    mutating func update(with results: [CompetitionResult]) -> (results: [CompetitionResult], changed: Bool) {
        var changed = false
        var kept: [String: ResultMarks] = [:]
        var updated: [CompetitionResult] = []
        updated.reserveCapacity(results.count)
        for result in results {
            let key = Self.key(result.id)
            if !result.hasMarks {
                updated.append(result)
            } else if let inline = result.rounds {
                let marks = ResultMarks(rounds: inline, judges: result.judges ?? [])
                if byId[key] != marks { changed = true }
                kept[key] = marks
                updated.append(result)
            } else if let cached = byId[key] {
                kept[key] = cached
                updated.append(result.attaching(cached))
            } else {
                updated.append(result)
            }
        }
        if kept.count != byId.count { changed = true }
        if changed { byId = kept }
        return (updated, changed)
    }

    mutating func store(_ marks: [UUID: ResultMarks]) {
        for (id, marks) in marks { byId[Self.key(id)] = marks }
    }

    /// New marks were saved for these results: what is kept of them is out of date.
    mutating func drop(_ ids: [UUID]) {
        for id in ids { byId[Self.key(id)] = nil }
    }
}
