//
//  PDFExportServiceTests.swift
//  DF869wTests
//

import Testing
import PDFKit
import UIKit
@testable import DF869w

@Suite("PDFExportService")
struct PDFExportServiceTests {

    @Test func generatePDFProducesValidData() throws {
        let service = PDFExportService()
        let image = try createTestImage()
        let data = service.generatePDF(pageImages: [image], pageSize: CGSize(width: 612, height: 792))
        #expect(data != nil)
        #expect(data!.count > 0)
        let doc = PDFDocument(data: data!)
        #expect(doc != nil)
        #expect(doc!.pageCount == 1)
    }

    @Test func generatePDFMultiplePages() throws {
        let service = PDFExportService()
        let image = try createTestImage()
        let data = service.generatePDF(pageImages: [image, image, image])
        #expect(data != nil)
        let doc = PDFDocument(data: data!)
        #expect(doc != nil)
        #expect(doc!.pageCount == 3)
    }

    private func createTestImage() throws -> UIImage {
        let size = CGSize(width: 100, height: 100)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }
}
