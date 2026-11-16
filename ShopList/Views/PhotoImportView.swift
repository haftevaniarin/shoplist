import SwiftUI
import SwiftData
import PhotosUI
import VisionKit
import AVFoundation

@MainActor struct PhotoImportView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var existing: [ShoppingItem]
    let listModel: ShoppingListViewModel
    let onImported: (Int) -> Void
    private let showChoicesInitially: Bool
    @State private var model = PhotoImportViewModel()
    @State private var showingChoices = false
    @State private var showingLibrary = false
    @State private var showingScanner = false
    @State private var selection: PhotosPickerItem?
    @State private var cameraPermissionDenied = false
    @State private var pendingScan: Result<[Data], Error>?
    @State private var cameraRequest: Task<Void, Never>?
    @State private var didShowInitialChoices = false

    private var existingNames: [String] { existing.map(\.name) }
    private var importItems: [ParsedItem] { model.itemsToImport(existingNames: existingNames) }

    init(listModel: ShoppingListViewModel, previewModel: PhotoImportViewModel? = nil,
         showChoicesInitially: Bool = true, onImported: @escaping (Int) -> Void = { _ in }) {
        self.listModel = listModel
        self.onImported = onImported
        self.showChoicesInitially = showChoicesInitially
        _model = State(initialValue: previewModel ?? PhotoImportViewModel())
    }

    var body: some View {
        NavigationStack {
            Group {
                if model.isProcessing {
                    VStack(spacing: Theme.Space.large) {
                        Image(systemName: "doc.text.viewfinder").font(.system(size: 64))
                            .foregroundStyle(Theme.primary)
                            .symbolEffect(.pulse, options: .speed(3), isActive: !reduceMotion)
                            .accessibilityHidden(true)
                        ProgressView("Finding the yummy stuff…").font(Theme.Typography.heading)
                        Text("Reading your note right here on your device.")
                            .font(Theme.Typography.detail).foregroundStyle(Theme.secondaryText)
                            .multilineTextAlignment(.center)
                        PillButton(title: "Cancel Reading", symbol: "xmark") { model.cancel() }
                    }.frame(maxWidth: .infinity, maxHeight: .infinity).padding(Theme.Space.large)
                } else if model.hasReview {
                    ImportReviewView(model: model, existingNames: existingNames) {
                        let items = importItems
                        guard !items.isEmpty else { return }
                        if listModel.insert(items, context: context) {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            onImported(items.count)
                            dismiss()
                        } else { model.errorMessage = listModel.errorMessage }
                    }
                } else {
                    ContentUnavailableView {
                        VStack(spacing: Theme.Space.regular) {
                            Image(systemName: "doc.text.viewfinder").font(.system(size: 64))
                                .foregroundStyle(Theme.primary).padding(Theme.Space.large)
                                .background(Theme.category(.produce).fill, in: RoundedRectangle(cornerRadius: Theme.Radius.card))
                                .accessibilityHidden(true)
                            Text("A note becomes a list").font(Theme.Typography.navigation).foregroundStyle(Theme.primary)
                        }
                    } description: {
                        Text("Snap your shopping note. We’ll find the items, and you get the final say.")
                            .font(Theme.Typography.body).foregroundStyle(Theme.secondaryText)
                    } actions: {
                        PillButton(title: "Choose a Photo", symbol: "camera.fill", kind: .accent) { showingChoices = true }
                        #if targetEnvironment(simulator)
                        Button("Try Sample Note") {
                            model.review(text: MockOCR.text, existingNames: existingNames)
                        }.accessibilityIdentifier("sampleNoteButton")
                        #endif
                    }
                }
            }
            .navigationTitle(model.hasReview ? "Review Items" : "Add from Photo")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(model.hasReview ? "Review Items" : "Add from Photo")
                        .font(Theme.Typography.heading).foregroundStyle(Theme.primary)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { model.cancel(); dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    if model.hasReview { Button("New Photo", systemImage: "camera") { showingChoices = true } }
                }
            }
            .confirmationDialog("Add Items from a Photo", isPresented: $showingChoices, titleVisibility: .visible) {
                Button("Take Photo") { requestCamera() }
                Button("Choose from Library") { showingLibrary = true }
                #if targetEnvironment(simulator)
                Button("Try Sample Note") { model.review(text: MockOCR.text, existingNames: existingNames) }
                    .accessibilityIdentifier("sampleNoteChoice")
                #endif
                Button("Cancel", role: .cancel) {}
            }
            .photosPicker(isPresented: $showingLibrary, selection: $selection, matching: .images, photoLibrary: .shared())
            .onChange(of: selection) { _, value in
                if let value { model.load(value, existingNames: existingNames); selection = nil }
            }
            .fullScreenCover(isPresented: $showingScanner, onDismiss: processPendingScan) {
                DocumentScanner { result in
                    pendingScan = result
                    showingScanner = false
                } onCancel: { showingScanner = false }
                .ignoresSafeArea()
            }
            .alert("Let’s Try That Again", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
                if cameraPermissionDenied {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }
                    Button("Retry Camera") { requestCamera() }
                } else {
                    Button("Retry") {
                        if model.canRetryImage { model.retry(existingNames: existingNames) }
                        else { showingChoices = true }
                    }
                }
                Button("Choose Another Photo") { showingLibrary = true }
                Button("Cancel", role: .cancel) { model.errorMessage = nil }
            } message: { Text(friendlyError) }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active && cameraPermissionDenied && AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
                    cameraPermissionDenied = false
                    model.errorMessage = nil
                }
            }
            .onDisappear { cameraRequest?.cancel(); model.cancel() }
            .onAppear {
                if !didShowInitialChoices && showChoicesInitially {
                    didShowInitialChoices = true
                    showingChoices = true
                }
            }
            .shopListStyle()
        }
        .shopListStyle()
    }

    private var friendlyError: String {
        let message = model.errorMessage ?? "Please try another photo."
        if message.contains("No text was found") || message.contains("difficult to read") || message.contains("photo couldn’t be read") {
            return "Hmm, I couldn’t read that one. Try a little more light?\n\n" + message
        }
        return message
    }

    private func requestCamera() {
        cameraRequest?.cancel()
        cameraRequest = Task { @MainActor in
            guard VNDocumentCameraViewController.isSupported else {
                model.errorMessage = "Document capture isn’t available on this device. Choose a library photo instead. In the Simulator, you can also try the sample note."
                return
            }
            let status = AVCaptureDevice.authorizationStatus(for: .video)
            var authorized = status == .authorized
            if status == .notDetermined { authorized = await AVCaptureDevice.requestAccess(for: .video) }
            guard !Task.isCancelled else { return }
            guard authorized else {
                cameraPermissionDenied = true
                model.errorMessage = "Camera access is disabled. Enable Camera for Jot & Shop in Settings, then retry, or choose a photo from your library."
                return
            }
            cameraPermissionDenied = false
            showingScanner = true
        }
    }

    private func processPendingScan() {
        guard let result = pendingScan else { return }
        pendingScan = nil
        switch result {
        case .success(let images): model.process(images, existingNames: existingNames)
        case .failure: model.errorMessage = "The camera couldn’t capture your note. Try again or choose a library photo."
        }
    }
}
