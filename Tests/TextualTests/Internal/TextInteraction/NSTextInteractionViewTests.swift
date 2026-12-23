#if TEXTUAL_ENABLE_TEXT_SELECTION && canImport(AppKit) && !targetEnvironment(macCatalyst)
  import AppKit
  import SwiftUI
  import Testing

  @testable import Textual

  @MainActor
  struct NSTextInteractionViewTests {
    @Test
    func menuItemPrecedesSystemActionsAndReceivesSelection() throws {
      let model = try TextSelectionModel(fixtureName: "two-paragraphs-bidi")
      let view = NSTextInteractionView(
        model: model, exclusionRects: [], openURL: OpenURLAction { _ in .handled })
      var received: [String] = []
      view.menuItem = TextSelectionMenuItem(title: "Ask") { received.append($0) }

      // 没有选区时菜单是空的
      #expect(view.makeContextMenu().items.isEmpty)

      model.selectedRange = TextRange(start: model.startPosition, end: model.endPosition)
      let expected = try #require(model.selectedPlainText)
      let item = try #require(view.makeContextMenu().items.first)
      #expect(item.title == "Ask")
      _ = view.perform(item.action, with: item)
      #expect(received == [expected])
      #expect(model.selectedRange == nil)

      // 不设自定义项时和原来一样：分享、分隔线、复制
      view.menuItem = nil
      model.selectedRange = TextRange(start: model.startPosition, end: model.endPosition)
      #expect(view.makeContextMenu().items.count == 3)
    }
  }
#endif
