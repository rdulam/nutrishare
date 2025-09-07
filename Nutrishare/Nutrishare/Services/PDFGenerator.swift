import Foundation
import PDFKit
import UIKit

class PDFGenerator {
    func generatePDF(for mealPlan: MealPlan) -> URL? {
        let pdfMetaData = [
            kCGPDFContextCreator: "Nutrishare",
            kCGPDFContextAuthor: "Nutrishare App",
            kCGPDFContextTitle: "Plan Summary - \(mealPlan.name)"
        ]
        
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageWidth = 8.5 * 72.0
        let pageHeight = 11 * 72.0
        let pageRect = CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        let data = renderer.pdfData { context in
            context.beginPage()
            
            var yPosition: CGFloat = 50
            let margin: CGFloat = 50
            let contentWidth = pageWidth - (margin * 2)
            
            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.black
            ]
            
            let headingAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18, weight: .semibold),
                .foregroundColor: UIColor.black
            ]
            
            let subheadingAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14, weight: .medium),
                .foregroundColor: UIColor.darkGray
            ]
            
            let bodyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 12),
                .foregroundColor: UIColor.black
            ]
            
            yPosition = drawText("Meal Consumption Report", at: CGPoint(x: margin, y: yPosition), attributes: titleAttributes)
            yPosition += 10
            
            yPosition = drawText("Plan: \(mealPlan.name)", at: CGPoint(x: margin, y: yPosition), attributes: subheadingAttributes)
            yPosition += 5
            
            yPosition = drawText("Period: \(mealPlan.dateRangeString)", at: CGPoint(x: margin, y: yPosition), attributes: subheadingAttributes)
            yPosition += 20
            
            yPosition = drawText("Meals Consumed", at: CGPoint(x: margin, y: yPosition), attributes: headingAttributes)
            yPosition += 15
            
            // Create a dictionary of logs grouped by date
            let logsGrouped = Dictionary(grouping: mealPlan.dailyLogs) { log in
                Calendar.current.startOfDay(for: log.date)
            }
            
            // Determine the date range to show
            let endDate = mealPlan.endDate ?? Date()
            let totalDays = Calendar.current.dateComponents([.day], from: mealPlan.startDate, to: endDate).day ?? 0
            
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE, MMM d, yyyy"
            
            // Show all days in the plan period
            for dayOffset in 0...totalDays {
                guard let currentDate = Calendar.current.date(byAdding: .day, value: dayOffset, to: mealPlan.startDate) else {
                    continue
                }
                
                let dayStart = Calendar.current.startOfDay(for: currentDate)
                let dateString = formatter.string(from: currentDate)
                
                if yPosition > pageHeight - 150 {
                    context.beginPage()
                    yPosition = 50
                }
                
                yPosition = drawText(dateString, at: CGPoint(x: margin, y: yPosition), attributes: subheadingAttributes)
                yPosition += 10
                
                if let logs = logsGrouped[dayStart], !logs.isEmpty {
                    // Show logged meals for this day
                    for log in logs.sorted(by: { $0.mealTime.sortOrder < $1.mealTime.sortOrder }) {
                        if yPosition > pageHeight - 100 {
                            context.beginPage()
                            yPosition = 50
                        }
                        yPosition = drawText("• \(log.recipeName) - \(log.mealTime.rawValue)", at: CGPoint(x: margin + 15, y: yPosition), attributes: bodyAttributes)
                        yPosition += 5
                    }
                } else {
                    // Show no meals logged for this day
                    yPosition = drawText("• No meals logged", at: CGPoint(x: margin + 15, y: yPosition), attributes: bodyAttributes)
                    yPosition += 5
                }
                yPosition += 10
            }
            
            if let summary = mealPlan.summaryText {
                if yPosition > pageHeight - 200 {
                    context.beginPage()
                    yPosition = 50
                }
                
                yPosition += 10 // Add some spacing before summary
                yPosition = drawText("Plan Summary", at: CGPoint(x: margin, y: yPosition), attributes: headingAttributes)
                yPosition += 15
                
                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.alignment = .left
                paragraphStyle.lineBreakMode = .byWordWrapping
                paragraphStyle.lineSpacing = 2
                
                let summaryAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 12),
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: paragraphStyle
                ]
                
                let lines = summary.components(separatedBy: "\n")
                for line in lines {
                    if yPosition > pageHeight - 50 {
                        context.beginPage()
                        yPosition = 50
                    }
                    
                    let attributedLine = NSAttributedString(string: line, attributes: summaryAttributes)
                    let lineHeight = attributedLine.boundingRect(
                        with: CGSize(width: contentWidth, height: CGFloat.greatestFiniteMagnitude),
                        options: [.usesLineFragmentOrigin, .usesFontLeading],
                        context: nil
                    ).height
                    
                    attributedLine.draw(in: CGRect(x: margin, y: yPosition, width: contentWidth, height: lineHeight + 5))
                    yPosition += lineHeight + 5
                }
            }
        }
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let pdfPath = documentsPath.appendingPathComponent("plan_\(mealPlan.id.uuidString).pdf")
        
        do {
            try data.write(to: pdfPath)
            return pdfPath
        } catch {
            print("Failed to write PDF: \(error)")
            return nil
        }
    }
    
    private func drawText(_ text: String, at point: CGPoint, attributes: [NSAttributedString.Key: Any]) -> CGFloat {
        let attributedString = NSAttributedString(string: text, attributes: attributes)
        attributedString.draw(at: point)
        
        let size = attributedString.boundingRect(
            with: CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude),
            options: [],
            context: nil
        )
        
        return point.y + size.height
    }
}