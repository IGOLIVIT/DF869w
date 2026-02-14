//
//  SmartNamingServiceTests.swift
//  DF869wTests
//

import Testing
@testable import DF869w

@Suite("SmartNamingService")
struct SmartNamingServiceTests {

    @Test func suggestTitleFromInvoiceKeyword() {
        let service = SmartNamingService()
        let text = "INVOICE\nCompany ABC\nDate: 2024-01-15"
        let title = service.suggestTitle(from: text)
        #expect(title != nil)
        #expect(title!.contains("Invoice") || title!.contains("2024"))
    }

    @Test func suggestTitleFromReceiptKeyword() {
        let service = SmartNamingService()
        let text = "Receipt\nCoffee shop\nTotal 5.99"
        let title = service.suggestTitle(from: text)
        #expect(title != nil)
        #expect(title!.contains("Receipt"))
    }

    @Test func suggestTitleReturnsNilForEmpty() {
        let service = SmartNamingService()
        #expect(service.suggestTitle(from: "") == nil)
        #expect(service.suggestTitle(from: "   ") == nil)
    }

    @Test func suggestTitleUsesFirstLineWhenNoKeywords() {
        let service = SmartNamingService()
        let text = "Meeting notes from Monday"
        let title = service.suggestTitle(from: text)
        #expect(title != nil)
        #expect(title == "Meeting notes from Monday" || title!.hasPrefix("Meeting"))
    }
}
