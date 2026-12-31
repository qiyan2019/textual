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

    // 每条消息一个选区模型，互相不知道对方；点到别处就取消，否则会同时留着几处高亮。
    @Test
    func clickingElsewhereDismissesSelection() throws {
      func makeView(x: CGFloat) throws -> NSTextInteractionView {
        let view = NSTextInteractionView(
          model: try TextSelectionModel(fixtureName: "two-paragraphs-bidi"),
          exclusionRects: [], openURL: OpenURLAction { _ in .handled })
        view.frame = CGRect(x: x, y: 0, width: 100, height: 100)
        return view
      }
      let message = try makeView(x: 0)
      let other = try makeView(x: 100)
      let window = NSWindow(
        contentRect: CGRect(x: 0, y: 0, width: 300, height: 100), styleMask: .borderless,
        backing: .buffered, defer: false)
      window.isReleasedWhenClosed = false
      // 点空白会让可拖动的窗口进入拖窗循环，等不到松手就卡住
      window.isMovable = false
      window.contentView?.addSubview(message)
      window.contentView?.addSubview(other)

      let scroller = NSScroller(frame: CGRect(x: 280, y: 0, width: 20, height: 100))
      window.contentView?.addSubview(scroller)

      func click(x: CGFloat, _ type: NSEvent.EventType = .leftMouseDown) throws {
        let event = try #require(
          NSEvent.mouseEvent(
            with: type, location: CGPoint(x: x, y: 50), modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1,
            pressure: 1))
        NSApplication.shared.sendEvent(event)
      }
      func select() {
        message.model.selectedRange = TextRange(
          start: message.model.startPosition, end: message.model.endPosition)
      }

      for (place, x) in [("另一条消息", 150.0), ("空白", 250.0)] {
        select()
        try click(x: x)
        #expect(message.model.selectedRange == nil, "点\(place)后选区还在")
      }
      // 右键只弹菜单，拖滚动条只是挪画面
      select()
      try click(x: 250, .rightMouseDown)
      #expect(message.model.selectedRange != nil)
      try click(x: 290)
      #expect(message.model.selectedRange != nil)

      // 移出窗口后不再监听，放回来接着管
      select()
      message.removeFromSuperview()
      try click(x: 250)
      #expect(message.model.selectedRange != nil)
      window.contentView?.addSubview(message)
      try click(x: 250)
      #expect(message.model.selectedRange == nil)
    }
  }
#endif
