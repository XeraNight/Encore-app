import UIKit

/// The round glass button above the keyboard that puts it away, the same one on every screen with a text field.
/// It is attached in one place, when any field starts editing, so a new screen has it without doing anything.
@MainActor
enum KeyboardCloseButton {
    static func install() {
        for name in [UITextField.textDidBeginEditingNotification, UITextView.textDidBeginEditingNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { notification in
                MainActor.assumeIsolated { attach(to: notification.object) }
            }
        }
    }

    private static func attach(to field: Any?) {
        if let textField = field as? UITextField {
            // An alert has its own buttons, and a field with its own bar keeps it.
            guard isFree(textField.inputAccessoryView), !isInAlert(textField) else { return }
            textField.inputAccessoryView = Bar(closing: textField)
            textField.reloadInputViews()
        } else if let textView = field as? UITextView {
            // The figure's notes have the button in their own format bar.
            guard textView.isEditable, !(textView is NotesTextView), isFree(textView.inputAccessoryView) else { return }
            textView.inputAccessoryView = Bar(closing: textView)
            textView.reloadInputViews()
        }
    }

    /// SwiftUI puts an empty holder of no height on its fields; that one is free to replace.
    private static func isFree(_ accessory: UIView?) -> Bool {
        (accessory?.frame.height ?? 0) == 0
    }

    private static func isInAlert(_ view: UIView) -> Bool {
        sequence(first: view as UIResponder, next: \.next).contains { $0 is UIAlertController }
    }

    /// A clear strip with the button at its right end; a tap beside the button goes through to the screen.
    private final class Bar: UIView {
        private let button: UIButton

        init(closing field: UIResponder) {
            var look = UIButton.Configuration.glass()
            look.image = UIImage(systemName: "keyboard.chevron.compact.down",
                                 withConfiguration: UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold))
            look.baseForegroundColor = .white
            look.cornerStyle = .capsule
            button = UIButton(configuration: look, primaryAction: UIAction { [weak field] _ in
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                field?.resignFirstResponder()
            })
            super.init(frame: CGRect(x: 0, y: 0, width: 0, height: 52))
            autoresizingMask = .flexibleWidth
            backgroundColor = .clear
            button.accessibilityLabel = String(localized: "Skryť klávesnicu")
            button.translatesAutoresizingMaskIntoConstraints = false
            addSubview(button)
            NSLayoutConstraint.activate([
                button.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
                button.centerYAnchor.constraint(equalTo: centerYAnchor),
                button.widthAnchor.constraint(equalToConstant: 52),
                button.heightAnchor.constraint(equalToConstant: 44)
            ])
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("not used") }

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
            button.frame.contains(point)
        }
    }
}
