import XCTest
@testable import GearCore

final class CustomsListTests: XCTestCase {
    func testNumbersLinesAndAddsSerial() {
        let list = CustomsList(entries: [
            CustomsEntry(name: "Sony FX6 body", serial: "5012345", unitValue: 5998, unitWeightKg: 0.89, origin: "Japan"),
            CustomsEntry(name: "  Tripod  ", serial: " "),
        ], currencyCode: "USD")

        XCTAssertEqual(list.lines.map(\.number), [1, 2])
        XCTAssertEqual(list.lines[0].description, "Sony FX6 body, S/N 5012345")
        XCTAssertEqual(list.lines[1].description, "Tripod")
    }

    func testQuantityMultipliesValueAndWeight() {
        let list = CustomsList(entries: [
            CustomsEntry(name: "V-mount battery", quantity: 4, unitValue: 329, unitWeightKg: 1.0, origin: "China"),
            CustomsEntry(name: "Lens", unitValue: 2298, unitWeightKg: 0.7, origin: "Japan"),
        ], currencyCode: "USD")

        XCTAssertEqual(list.lines[0].value, 1316)
        XCTAssertEqual(list.lines[0].weightKg, 4.0)
        XCTAssertEqual(list.totalPieces, 5)
        XCTAssertEqual(list.totalValue, 3614, accuracy: 0.001)
        XCTAssertEqual(list.totalWeightKg, 4.7, accuracy: 0.001)
    }

    func testZeroQuantityCountsAsOne() {
        let list = CustomsList(entries: [CustomsEntry(name: "Cable", quantity: 0, unitValue: 10)], currencyCode: "EUR")
        XCTAssertEqual(list.lines[0].pieces, 1)
        XCTAssertEqual(list.lines[0].value, 10)
    }

    func testWarningsCountMissingFields() {
        let list = CustomsList(entries: [
            CustomsEntry(name: "A"),
            CustomsEntry(name: "B", unitValue: 5),
            CustomsEntry(name: "C", unitValue: 5, unitWeightKg: 1, origin: "Italy"),
        ], currencyCode: "USD")

        XCTAssertEqual(list.warnings, [
            "1 item has no value.",
            "2 items have no weight.",
            "2 items have no country of origin.",
        ])
    }

    func testCSVHeaderRowsAndTotal() {
        let list = CustomsList(entries: [
            CustomsEntry(name: "Monitor, 7 inch", serial: "C7-1", quantity: 2, unitValue: 999.5, unitWeightKg: 0.65, origin: "United States"),
            CustomsEntry(name: "Mic \"416\""),
        ], currencyCode: "EUR")

        let rows = list.csv().components(separatedBy: "\r\n")
        XCTAssertEqual(rows[0], "Item No.,Description of goods (with serial number),Number of pieces,Weight (kg),Value (EUR),Country of origin")
        XCTAssertEqual(rows[1], "1,\"Monitor, 7 inch, S/N C7-1\",2,1.30,1999.00,United States")
        XCTAssertEqual(rows[2], "2,\"Mic \"\"416\"\"\",1,,,")
        XCTAssertEqual(rows[3], ",Total,3,1.30,1999.00,")
        XCTAssertEqual(rows[4], "")
    }

    func testMoneyFormatsWithCurrency() {
        let text = Money.format(1234.5, code: "USD", locale: Locale(identifier: "en_US"))
        XCTAssertEqual(text, "$1,234.50")
        XCTAssertEqual(Weight.format(4.7, locale: Locale(identifier: "en_US")), "4.7 kg")
    }
}
