//
//  SmartNamingService.swift
//  DF869w
//

import Foundation

/// Suggests a document title from OCR text using local heuristics (invoice, receipt, date, company-like tokens).
protocol SmartNamingServiceProtocol: Sendable {
    func suggestTitle(from ocrText: String) -> String?
}

final class SmartNamingService: SmartNamingServiceProtocol, @unchecked Sendable {
    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    func suggestTitle(from ocrText: String) -> String? {
        let text = ocrText.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }

        var tokens: [String] = []
        let lower = text.lowercased()

        if lower.contains("invoice") || lower.contains("rechnung") || lower.contains("счёт") {
            tokens.append("Invoice")
        }
        if lower.contains("receipt") || lower.contains("quittung") || lower.contains("чек") || lower.contains("receipt") {
            tokens.append("Receipt")
        }
        if lower.contains("contract") || lower.contains("vertrag") || lower.contains("договор") {
            tokens.append("Contract")
        }

        if let date = extractFirstDate(from: text) {
            tokens.append(dateFormatter.string(from: date))
        }

        if let company = extractCompanyLike(from: text) {
            let clean = company.prefix(30).trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty { tokens.append(String(clean)) }
        }

        if tokens.isEmpty {
            let firstLine = text.components(separatedBy: .newlines).first?.trimmingCharacters(in: .whitespaces)
            if let line = firstLine, line.count > 2, line.count < 50 {
                return line
            }
            return nil
        }
        return tokens.joined(separator: " ")
    }

    private func extractFirstDate(from text: String) -> Date? {
        let patterns = [
            "\\d{1,2}[-/.]\\d{1,2}[-/.]\\d{2,4}",
            "\\d{4}[-/.]\\d{1,2}[-/.]\\d{1,2}",
            "\\d{1,2}\\s+(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\\s+\\d{2,4}"
        ]
        for pattern in patterns {
            if let range = text.range(of: pattern, options: .regularExpression) {
                let substr = String(text[range])
                let formatters = [
                    "dd.MM.yyyy", "dd/MM/yyyy", "dd-MM-yyyy",
                    "yyyy-MM-dd", "MM/dd/yyyy", "d.M.yyyy"
                ]
                for fmt in formatters {
                    let f = DateFormatter()
                    f.dateFormat = fmt
                    if let date = f.date(from: substr.replacingOccurrences(of: "/", with: ".").replacingOccurrences(of: "-", with: ".")) {
                        return date
                    }
                }
            }
        }
        return nil
    }

    private func extractCompanyLike(from text: String) -> String? {
        let lines = text.components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }
        for line in lines.prefix(10) {
            if line.count >= 3, line.count <= 40, !line.contains("invoice"), !line.contains("receipt"),
               !line.allSatisfy({ $0.isNumber || $0.isPunctuation }) {
                return line
            }
        }
        return nil
    }
}
