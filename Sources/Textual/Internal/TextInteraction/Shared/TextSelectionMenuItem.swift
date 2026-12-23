import SwiftUI

// MARK: - Overview
//
// `TextSelectionMenuItem` is an app-provided action shown in the selection menu next to the
// built-in copy and share actions. It travels through the environment so the platform
// interaction views can pick it up without knowing about the call site.

#if TEXTUAL_ENABLE_TEXT_SELECTION
  struct TextSelectionMenuItem {
    let title: String
    /// Receives the selected text formatted the same way as the plain-text copy.
    let action: @MainActor (String) -> Void
  }

  extension EnvironmentValues {
    @Entry var textSelectionMenuItem: TextSelectionMenuItem? = nil
  }

  extension TextSelectionModel {
    /// The plain text of the current selection, or `nil` when nothing is selected.
    @MainActor var selectedPlainText: String? {
      guard let selectedRange, !selectedRange.isCollapsed else {
        return nil
      }
      return Formatter(attributedText(in: selectedRange)).plainText()
    }
  }
#endif
