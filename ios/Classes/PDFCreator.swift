// Created by Hamza Ali on 2026-10-20.

import UIKit

enum PDFCreationError: LocalizedError {
    case emptyDocument

    var code: String { "pdf_empty" }
    var errorDescription: String? { "The invoice renderer produced an empty PDF." }
}

class PDFCreator {
    class func create(printFormatter: UIPrintFormatter, size: CGSize, margins: [Int]) throws -> URL {
        let renderer = UIPrintPageRenderer()
        renderer.addPrintFormatter(printFormatter, startingAtPageAt: 0)
        let page = CGRect(origin: .zero, size: size)
        let printable = CGRect(
            x: CGFloat(margins[0]), y: CGFloat(margins[1]),
            width: size.width - CGFloat(margins[0]) - CGFloat(margins[2]),
            height: size.height - CGFloat(margins[1]) - CGFloat(margins[3])
        )
        renderer.setValue(page, forKey: "paperRect")
        renderer.setValue(printable, forKey: "printableRect")
        let data = NSMutableData()
        UIGraphicsBeginPDFContextToData(data, page, nil)
        do {
            defer { UIGraphicsEndPDFContext() }
            guard renderer.numberOfPages > 0 else { throw PDFCreationError.emptyDocument }
            renderer.prepare(forDrawingPages: NSRange(location: 0, length: renderer.numberOfPages))
            for pageIndex in 0..<renderer.numberOfPages {
                UIGraphicsBeginPDFPageWithInfo(page, nil)
                renderer.drawPage(at: pageIndex, in: page)
            }
        }
        let output = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("pdf")
        try data.write(to: output, options: .atomic)
        return output
    }
}
