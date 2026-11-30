import UIKit

/// Draws the customs list as a landscape US Letter PDF, in ATA carnet general list order.
enum CustomsPDF {
    private struct Column {
        let title: String
        let width: CGFloat
        let alignment: NSTextAlignment
    }

    static func make(list: CustomsList, title: String, holder: String, carnetNumber: String) -> Data {
        let page = CGRect(x: 0, y: 0, width: 792, height: 612)
        let margin: CGFloat = 36
        let padding: CGFloat = 4
        let bottomLimit = page.height - margin - 24

        let columns = [
            Column(title: "Item No.", width: 50, alignment: .left),
            Column(title: "Description of goods (with serial number)", width: 316, alignment: .left),
            Column(title: "Pieces", width: 54, alignment: .right),
            Column(title: "Weight (kg)", width: 76, alignment: .right),
            Column(title: "Value (\(list.currencyCode))", width: 104, alignment: .right),
            Column(title: "Country of origin", width: 120, alignment: .left),
        ]

        let bodyFont = UIFont.systemFont(ofSize: 10)
        let headFont = UIFont.boldSystemFont(ofSize: 10)

        func attributes(_ font: UIFont, _ alignment: NSTextAlignment, color: UIColor = .black) -> [NSAttributedString.Key: Any] {
            let style = NSMutableParagraphStyle()
            style.alignment = alignment
            style.lineBreakMode = .byWordWrapping
            return [.font: font, .paragraphStyle: style, .foregroundColor: color]
        }

        func height(of cells: [String], font: UIFont) -> CGFloat {
            var tallest: CGFloat = 0
            for (index, text) in cells.enumerated() {
                let column = columns[index]
                let box = (text as NSString).boundingRect(
                    with: CGSize(width: column.width - padding * 2, height: .greatestFiniteMagnitude),
                    options: [.usesLineFragmentOrigin, .usesFontLeading],
                    attributes: attributes(font, column.alignment),
                    context: nil)
                tallest = max(tallest, ceil(box.height))
            }
            return tallest + padding * 2
        }

        let dateText = DateFormatter.localizedString(from: Date(), dateStyle: .long, timeStyle: .none)

        let renderer = UIGraphicsPDFRenderer(bounds: page)
        return renderer.pdfData { context in
            let cg = context.cgContext
            var y: CGFloat = 0
            var pageNumber = 0

            func line(at lineY: CGFloat, weight: CGFloat = 0.5) {
                cg.setStrokeColor(UIColor.gray.cgColor)
                cg.setLineWidth(weight)
                cg.move(to: CGPoint(x: margin, y: lineY))
                cg.addLine(to: CGPoint(x: page.width - margin, y: lineY))
                cg.strokePath()
            }

            func drawRow(_ cells: [String], font: UIFont) {
                let rowHeight = height(of: cells, font: font)
                var x = margin
                for (index, text) in cells.enumerated() {
                    let column = columns[index]
                    let box = CGRect(x: x + padding, y: y + padding,
                                     width: column.width - padding * 2, height: rowHeight - padding * 2)
                    (text as NSString).draw(in: box, withAttributes: attributes(font, column.alignment))
                    x += column.width
                }
                y += rowHeight
                line(at: y)
            }

            func startPage() {
                context.beginPage()
                pageNumber += 1
                y = margin

                let heading = "General list: \(title)"
                (heading as NSString).draw(at: CGPoint(x: margin, y: y),
                                          withAttributes: attributes(.boldSystemFont(ofSize: 16), .left))
                y += 24

                var facts: [String] = []
                if !holder.trimmingCharacters(in: .whitespaces).isEmpty { facts.append("Holder: \(holder)") }
                if !carnetNumber.trimmingCharacters(in: .whitespaces).isEmpty { facts.append("Carnet no.: \(carnetNumber)") }
                facts.append(dateText)
                (facts.joined(separator: "     ") as NSString).draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: attributes(bodyFont, .left, color: .darkGray))
                y += 20

                line(at: y, weight: 1)
                drawRow(columns.map(\.title), font: headFont)

                let footer = "Page \(pageNumber). Prepared with GearCase. Check every line against your carnet before travel."
                (footer as NSString).draw(
                    at: CGPoint(x: margin, y: page.height - margin - 10),
                    withAttributes: attributes(.systemFont(ofSize: 8), .left, color: .gray))
            }

            startPage()

            for item in list.lines {
                let cells = [
                    String(item.number),
                    item.description,
                    String(item.pieces),
                    item.weightKg.map(CustomsList.decimal) ?? "",
                    item.value.map(CustomsList.decimal) ?? "",
                    item.origin,
                ]
                if y + height(of: cells, font: bodyFont) > bottomLimit {
                    startPage()
                }
                drawRow(cells, font: bodyFont)
            }

            let totals = ["", "Total", String(list.totalPieces),
                          CustomsList.decimal(list.totalWeightKg),
                          CustomsList.decimal(list.totalValue), ""]
            if y + height(of: totals, font: headFont) > bottomLimit {
                startPage()
            }
            drawRow(totals, font: headFont)
        }
    }
}
