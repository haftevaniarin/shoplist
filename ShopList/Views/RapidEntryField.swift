import SwiftUI
import UIKit

/// UITextField preserves Return-to-add and normalizes multiline paste to comma entry.
struct RapidEntryField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let onSubmit: () -> Void

    func makeUIView(context: Context) -> PasteAwareTextField {
        let field = PasteAwareTextField()
        field.delegate = context.coordinator
        field.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .editingChanged)
        field.attributedPlaceholder = NSAttributedString(string: "What are we shopping for?", attributes: [.foregroundColor: UIColor(named: "ThemeSecondaryText") ?? .secondaryLabel])
        field.borderStyle = .none
        field.textColor = UIColor(named: "ThemeText")
        field.tintColor = UIColor(named: "ThemePrimary")
        field.returnKeyType = .done
        field.enablesReturnKeyAutomatically = true
        field.font = Theme.Typography.entry
        field.adjustsFontForContentSizeCategory = true
        field.autocapitalizationType = .sentences
        field.accessibilityLabel = "New grocery item"
        field.accessibilityHint = "Enter a name, quantity, or several items separated by commas. Return adds items."
        field.accessibilityIdentifier = "newItemField"
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateUIView(_ field: PasteAwareTextField, context: Context) {
        context.coordinator.parent = self
        field.wantsFocus = focused
        field.font = Theme.Typography.entry
        if field.text != text { field.text = text }
        if focused && !field.isFirstResponder {
            DispatchQueue.main.async { [weak field, weak coordinator = context.coordinator] in
                if coordinator?.parent.focused == true, field?.window != nil { field?.becomeFirstResponder() }
            }
        } else if !focused && field.isFirstResponder { field.resignFirstResponder() }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: PasteAwareTextField, context: Context) -> CGSize? {
        // A UIKit representable otherwise accepts all the proposed vertical space,
        // causing the bottom inset to cover the list while the keyboard is open.
        CGSize(width: proposal.width ?? uiView.intrinsicContentSize.width,
               height: max(44, uiView.intrinsicContentSize.height))
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: RapidEntryField
        init(_ parent: RapidEntryField) { self.parent = parent }
        @objc func changed(_ field: UITextField) { parent.text = field.text ?? "" }
        func textFieldDidBeginEditing(_ textField: UITextField) { parent.focused = true }
        func textFieldDidEndEditing(_ textField: UITextField) { parent.focused = false }
        func textFieldShouldReturn(_ textField: UITextField) -> Bool {
            parent.onSubmit()
            return false
        }
    }
}

final class PasteAwareTextField: UITextField {
    var wantsFocus = false

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil && wantsFocus {
            DispatchQueue.main.async { [weak self] in
                guard let self, wantsFocus, window != nil else { return }
                becomeFirstResponder()
            }
        }
    }

    override func paste(_ sender: Any?) {
        guard let pasted = UIPasteboard.general.string else { super.paste(sender); return }
        insertText(pasted.components(separatedBy: .newlines).joined(separator: ", "))
        sendActions(for: .editingChanged)
    }
}
