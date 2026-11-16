import Foundation
import Observation
import PhotosUI
import SwiftUI

@Observable @MainActor
final class PhotoImportViewModel {
    var candidates: [ReviewCandidate] = []
    var isProcessing = false
    var errorMessage: String?
    var hasReview = false
    private let service = OCRService()
    private var work: Task<Void, Never>?
    private var generation = UUID()
    private var lastImages: [Data] = []
    var canRetryImage: Bool { !lastImages.isEmpty }

    func process(_ images: [Data], existingNames: [String]) {
        cancel()
        lastImages = images
        errorMessage = nil
        isProcessing = true
        let token = generation
        work = Task { [weak self] in
            guard let self else { return }
            do {
                var pages: [String] = []
                for image in images {
                    try Task.checkCancellation()
                    pages.append(try await service.recognize(imageData: image))
                }
                try Task.checkCancellation()
                guard token == generation else { return }
                review(text: pages.joined(separator: "\n"), existingNames: existingNames)
            } catch {
                guard token == generation, !Task.isCancelled else { return }
                errorMessage = (error as? OCRFailure)?.errorDescription ?? "The photo couldn’t be read. Please try again or choose another image."
            }
            if token == generation { isProcessing = false }
        }
    }

    func load(_ selection: PhotosPickerItem, existingNames: [String]) {
        cancel()
        lastImages = []
        errorMessage = nil
        isProcessing = true
        let token = generation
        work = Task { [weak self] in
            guard let self else { return }
            do {
                guard let data = try await selection.loadTransferable(type: Data.self) else { throw OCRFailure.invalidImage }
                try Task.checkCancellation()
                guard token == generation else { return }
                lastImages = [data]
                let text = try await service.recognize(imageData: data)
                try Task.checkCancellation()
                guard token == generation else { return }
                review(text: text, existingNames: existingNames)
            } catch {
                guard token == generation, !Task.isCancelled else { return }
                errorMessage = (error as? OCRFailure)?.errorDescription ?? "This photo couldn’t be loaded. Choose a photo stored on this device or try again."
            }
            if token == generation { isProcessing = false }
        }
    }

    func review(text: String, existingNames: [String]) {
        let parsed = ItemParser.parseOCR(text, existingNames: existingNames)
        guard !parsed.isEmpty else {
            errorMessage = "No new items were found. The text may be unreadable, or these items may already be on your list. Try another photo."
            return
        }
        candidates = parsed.map(ReviewCandidate.init)
        hasReview = true
        errorMessage = nil
    }

    func itemsToImport(existingNames: [String]) -> [ParsedItem] {
        ItemParser.parseTyped(candidates.filter(\.isSelected).map(\.text).joined(separator: "\n"), existingNames: existingNames)
    }

    func retry(existingNames: [String]) {
        if !lastImages.isEmpty { process(lastImages, existingNames: existingNames) }
        else { errorMessage = nil }
    }

    func cancel() {
        generation = UUID()
        work?.cancel()
        work = nil
        isProcessing = false
    }
}
