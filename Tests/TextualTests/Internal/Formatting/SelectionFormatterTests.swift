import Foundation
import Testing

@testable import Textual

/// 选区导出：选区只落在一个列表项里时，列表符号 / 序号与缩进属于选区之外的结构，
/// 不应出现在拷贝结果里（Agito 聊天里选中一条列表项拷贝，粘贴出来多了「  • 」）。
struct SelectionFormatterTests {
  @Test func partialSelectionInsideUnorderedItemDropsMarker() throws {
    let formatter = try selection(
      of: "另一个会话有改动没提交",
      in: """
        - 位置：worktree
        - 另一个会话有改动没提交
        - 独有的 3 个提交
        """
    )

    #expect(formatter.plainText() == "另一个会话有改动没提交")
    // HTML 导出把非 ASCII 字符写成数字实体，这里只核对外层结构。
    let html = formatter.html()
    #expect(html.hasPrefix("<p>") && html.hasSuffix("</p>"))
    #expect(!html.contains("<ul>") && !html.contains("<li>"))
  }

  @Test func partialSelectionInsideOrderedItemDropsOrdinal() throws {
    let formatter = try selection(
      of: "Second",
      in: """
        1. First item
        2. Second item
        """
    )

    #expect(formatter.plainText() == "Second")
    #expect(formatter.html() == "<p>Second</p>")
  }

  @Test func selectionInsideNestedSingleItemsDropsEveryLevel() throws {
    let formatter = try selection(
      of: "one",
      in: """
        - Outer
          - Inner one
          - Inner two
        """
    )

    #expect(formatter.plainText() == "one")
  }

  @Test func selectionSpanningTwoItemsKeepsMarkers() throws {
    let formatter = try selection(
      of: "item",
      through: "Second",
      in: """
        - First item
        - Second item
        """
    )

    #expect(formatter.plainText() == "  • item\n  • Second")
  }

  /// 代码块的复制按钮（`CodeBlockProxy.copyToPasteboard`）导出的是代码块自己的片段，
  /// 它在列表项里时同样带着列表 intent：只应拷出代码本身。
  @Test func codeBlockInsideListItemExportsOnlyCode() throws {
    let markdown = """
      1. Run the tests:

         ```
         swift test
         ```
      """
    let attributed = try AttributedString(
      markdown: markdown,
      including: \.textual,
      options: .init(interpretedSyntax: .full)
    )
    let codeRun = try #require(
      attributed.runs.first { run in
        run.presentationIntent?.components.contains {
          if case .codeBlock = $0.kind { true } else { false }
        } ?? false
      }
    )
    var content = attributed[codeRun.range]
    // 与 StructuredText.CodeBlock 一致：去掉代码块末尾换行再交给 proxy。
    if let last = content.characters.indices.last, content.characters[last] == "\n" {
      content = content[..<last]
    }
    let formatter = Textual.Formatter(AttributedString(content))

    #expect(formatter.plainText() == "swift test")
    #expect(formatter.html() == "<pre><code>swift test</code></pre>")
  }

  // MARK: - 辅助

  /// 解析 markdown 后截取 `start` 起到 `end`（默认同 `start`）结束的片段，模拟一次选区拷贝。
  private func selection(
    of start: String,
    through end: String? = nil,
    in markdown: String
  ) throws -> Textual.Formatter {
    let attributed = try AttributedString(
      markdown: markdown,
      including: \.textual,
      options: .init(interpretedSyntax: .full)
    )
    let lower = try #require(attributed.range(of: start)).lowerBound
    let upperRange = try #require(
      attributed[lower...].range(of: end ?? start)
    )
    return Textual.Formatter(AttributedString(attributed[lower..<upperRange.upperBound]))
  }
}
