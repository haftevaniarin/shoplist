import Foundation
import Vision
import ImageIO

enum OCRFailure: LocalizedError {
    case invalidImage, noText, lowConfidence

    var errorDescription: String? {
        switch self {
        case .invalidImage: "This image couldn’t be opened. Choose another photo or take a new one."
        case .noText: "No text was found. Try a closer photo with the whole note in view and good lighting."
        case .lowConfidence: "The text is difficult to read; the photo may be blurry. Hold the camera steady and try a brighter, closer photo."
        }
    }
}

actor OCRService {
    func recognize(imageData: Data) async throws -> String {
        try Task.checkCancellation()
        let worker = OCRWorker(data: imageData)
        let task = Task.detached(priority: .userInitiated) { try worker.run() }
        return try await withTaskCancellationHandler {
            let result = try await task.value
            try Task.checkCancellation()
            return result
        } onCancel: {
            worker.cancel()
            task.cancel()
        }
    }
}

/// Vision owns its synchronous execution; cancel() is safe to call from another queue.
private final class OCRWorker: @unchecked Sendable {
    let data: Data
    let request: VNRecognizeTextRequest

    init(data: Data) {
        self.data = data
        request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["en-US"]
    }

    func cancel() { request.cancel() }

    func run() throws -> String {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw OCRFailure.invalidImage }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let rawOrientation = (properties?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1
        let orientation = CGImagePropertyOrientation(rawValue: rawOrientation) ?? .up
        try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
        try Task.checkCancellation()
        let observations = (request.results ?? []).sorted {
            if abs($0.boundingBox.midY - $1.boundingBox.midY) > 0.015 { return $0.boundingBox.midY > $1.boundingBox.midY }
            return $0.boundingBox.minX < $1.boundingBox.minX
        }
        let candidates = observations.compactMap { $0.topCandidates(1).first }
        guard !candidates.isEmpty else { throw OCRFailure.noText }
        let averageConfidence = candidates.reduce(Float(0)) { $0 + $1.confidence } / Float(candidates.count)
        guard averageConfidence >= 0.3 else { throw OCRFailure.lowConfidence }
        return candidates.map(\.string).joined(separator: "\n")
    }
}
