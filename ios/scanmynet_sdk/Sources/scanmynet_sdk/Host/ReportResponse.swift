import Foundation

/// Response of a successful report submission.
///
/// `data` is the shipped contract and is unchanged. The remaining fields were
/// added alongside it and are absent on older backends, so all are optional —
/// a missing non-optional key would throw, and the report would arrive without
/// its payload.
///
/// For the same reason `report` (and the other extras) decode fail-safe: the
/// payload mirrors the frontend contract and drifts with it, so a type
/// mismatch inside it degrades to `nil` — the submission already succeeded by
/// the time this body is parsed, and only `data` may fail the decode.
struct ReportResponse: Codable {
    let data: String
    let reportId: String?
    let customerId: String?
    let report: SMNReportPayload?

    enum CodingKeys: String, CodingKey {
        case data
        case reportId = "report_id"
        case customerId = "customer_id"
        case report
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        data = try container.decode(String.self, forKey: .data)
        reportId = ((try? container.decodeIfPresent(String.self, forKey: .reportId)) ?? nil)
        customerId = ((try? container.decodeIfPresent(String.self, forKey: .customerId)) ?? nil)
        report = ((try? container.decodeIfPresent(SMNReportPayload.self, forKey: .report)) ?? nil)
    }
}

/// Why a submitted report did not come back as a report.
public enum ReportSubmissionError: LocalizedError {
    /// The server answered, and refused it.
    case rejected(status: Int)
    /// The server answered with neither a body nor an error.
    case empty

    public var errorDescription: String? {
        switch self {
        case .rejected(let status):
            return "The report was rejected by the server (HTTP \(status))."
        case .empty:
            return "The server returned no response body for the report."
        }
    }
}

extension Optional where Wrapped == String {

    /// The string, or nil when it is absent *or blank*.
    ///
    /// The backend rejects an empty string where it accepts a missing one -
    /// "local_devices - manufacturer: ensure this value has at least 1
    /// characters" fails the whole submission after a complete scan. Several
    /// report fields come from Objective-C or from XML a device published,
    /// where "no value" arrives as "" rather than nil, so a plain `?? "unknown"`
    /// never fires. Collapsing both cases to nil makes it fire.
    var nonBlank: String? {
        guard let value = self,
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return value
    }
}
