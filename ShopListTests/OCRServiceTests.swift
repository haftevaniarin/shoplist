import XCTest
import UIKit
@testable import ShopList

final class OCRServiceTests: XCTestCase {
    @MainActor
    private func image(text: String) throws -> Data {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 1000, height: 700))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 1000, height: 700))
            (text as NSString).draw(in: CGRect(x: 60, y: 60, width: 880, height: 580), withAttributes: [
                .font: UIFont.systemFont(ofSize: 54), .foregroundColor: UIColor.black
            ])
        }
        return try XCTUnwrap(image.pngData())
    }

    func testOnDeviceRecognitionOfPrintedNote() async throws {
        let data = try await image(text: "2 milk\nbread\nbananas")
        let text = try await OCRService().recognize(imageData: data)
        XCTAssertEqual(ItemParser.parseOCR(text).map(\.name), ["milk", "bread", "bananas"])
    }

    func testBlankAndInvalidImagesHaveHelpfulFailures() async throws {
        let service = OCRService()
        do {
            _ = try await service.recognize(imageData: Data([0, 1, 2]))
            XCTFail("Invalid data should fail")
        } catch OCRFailure.invalidImage {} catch { XCTFail("Unexpected error: \(error)") }
        let blank = try await image(text: "")
        do {
            _ = try await service.recognize(imageData: blank)
            XCTFail("A blank photo should fail")
        } catch OCRFailure.noText {} catch { XCTFail("Unexpected error: \(error)") }
    }

    func testCancellationIsPropagated() async {
        let service = OCRService()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await service.recognize(imageData: Data())
        }
        do { _ = try await task.value; XCTFail("Cancelled OCR must not return text") }
        catch is CancellationError {} catch { XCTFail("Unexpected error: \(error)") }
    }
}
