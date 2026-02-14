//
//  PDFExportService.swift
//  DF869w
//

import Foundation
import UIKit
import PDFKit

protocol PDFExportServiceProtocol: Sendable {
    func generatePDF(pageImages: [UIImage], pageSize: CGSize?) -> Data?
    func writePDF(to url: URL, pageImages: [UIImage], pageSize: CGSize?) throws
}

final class PDFExportService: PDFExportServiceProtocol, @unchecked Sendable {
    func generatePDF(pageImages: [UIImage], pageSize: CGSize? = nil) -> Data? {
        let size = pageSize ?? CGSize(width: 612, height: 792)
        let pdfData = NSMutableData()
        guard let consumer = CGDataConsumer(data: pdfData) else { return nil }
        guard let pdfContext = CGContext(consumer: consumer, mediaBox: nil, nil) else { return nil }
        for image in pageImages {
            var pageRect = CGRect(origin: .zero, size: size)
            pdfContext.beginPage(mediaBox: &pageRect)
            let imageRect = fitImage(image, in: pageRect)
            if let cgImage = image.cgImage {
                pdfContext.draw(cgImage, in: imageRect)
            }
            pdfContext.endPage()
        }
        pdfContext.closePDF()
        return pdfData as Data
    }

    func writePDF(to url: URL, pageImages: [UIImage], pageSize: CGSize? = nil) throws {
        guard let data = generatePDF(pageImages: pageImages, pageSize: pageSize) else {
            throw PDFExportError.generationFailed
        }
        try data.write(to: url, options: .atomic)
    }

    private func fitImage(_ image: UIImage, in rect: CGRect) -> CGRect {
        let imageSize = image.size
        let scale = min(rect.width / imageSize.width, rect.height / imageSize.height)
        let width = imageSize.width * scale
        let height = imageSize.height * scale
        let x = rect.minX + (rect.width - width) / 2
        let y = rect.minY + (rect.height - height) / 2
        return CGRect(x: x, y: y, width: width, height: height)
    }
}

enum PDFExportError: LocalizedError {
    case generationFailed

    var errorDescription: String? {
        "Failed to generate PDF."
    }
}
