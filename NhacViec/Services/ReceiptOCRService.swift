import Foundation
import UIKit
import Vision

struct ScannedDocumentResult: Equatable {
    var suggestedTitle: String
    var amountText: String?
    var detectedDueDate: Date?
    var recognizedText: String
}

enum ReceiptOCRService {
    static func recognize(image: UIImage) async -> ScannedDocumentResult {
        guard let cgImage = image.cgImage else {
            return ScannedDocumentResult(suggestedTitle: "Ghi chú từ ảnh", amountText: nil, detectedDueDate: nil, recognizedText: "")
        }

        let lines: [String] = await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest { req, _ in
                    let observations = (req.results as? [VNRecognizedTextObservation]) ?? []
                    let strings = observations.compactMap { $0.topCandidates(1).first?.string }
                    continuation.resume(returning: strings)
                }
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["vi-VN", "en-US"]
                request.usesLanguageCorrection = true

                let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(returning: [])
                }
            }
        }

        return parseRecognizedLines(lines)
    }

    static func parseRecognizedLines(_ lines: [String]) -> ScannedDocumentResult {
        let joined = lines.joined(separator: "\n")
        let lower = joined.lowercased()

        // Detect amount (e.g. 450.000 đ, 1,250,000 VND)
        var amountText: String?
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,3}(?:[.,]\d{3})+)\s*(?:đ|vnd|vnđ|d)?"#, options: [.caseInsensitive]) {
            let range = NSRange(joined.startIndex..., in: joined)
            let matches = regex.matches(in: joined, range: range)
            if let last = matches.last, let swiftRange = Range(last.range, in: joined) {
                amountText = String(joined[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }

        // Detect due date (dd/MM/yyyy or dd-MM-yyyy)
        var dueDate: Date?
        if let regex = try? NSRegularExpression(pattern: #"(\d{1,2})[/\-](\d{1,2})[/\-](\d{2,4})"#) {
            let range = NSRange(joined.startIndex..., in: joined)
            if let match = regex.firstMatch(in: joined, range: range),
               let r1 = Range(match.range(at: 1), in: joined),
               let r2 = Range(match.range(at: 2), in: joined),
               let r3 = Range(match.range(at: 3), in: joined),
               let day = Int(joined[r1]),
               let month = Int(joined[r2]),
               var year = Int(joined[r3]) {
                if year < 100 { year += 2000 }
                let comps = DateComponents(year: year, month: month, day: day, hour: 9, minute: 0)
                dueDate = Calendar.current.date(from: comps)
            }
        }

        // Infer meaningful Vietnamese title
        let title: String
        if lower.contains("tiền điện") || lower.contains("evn") || lower.contains("điện lực") {
            title = amountText.map { "Thanh toán tiền điện (\($0))" } ?? "Thanh toán hóa đơn tiền điện"
        } else if lower.contains("tiền nước") || lower.contains("cấp nước") {
            title = amountText.map { "Thanh toán tiền nước (\($0))" } ?? "Thanh toán hóa đơn tiền nước"
        } else if lower.contains("internet") || lower.contains("viễn thông") || lower.contains("cước") {
            title = amountText.map { "Đóng cước mạng (\($0))" } ?? "Thanh toán hóa đơn mạng"
        } else if let firstNonEmpty = lines.first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            let prefix = String(firstNonEmpty.prefix(48))
            title = amountText.map { "\(prefix) — \($0)" } ?? prefix
        } else {
            title = "Nhắc việc từ ảnh quét"
        }

        return ScannedDocumentResult(
            suggestedTitle: title,
            amountText: amountText,
            detectedDueDate: dueDate,
            recognizedText: joined
        )
    }
}
