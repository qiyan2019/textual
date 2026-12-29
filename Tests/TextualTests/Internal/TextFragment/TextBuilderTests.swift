#if os(macOS)
  import SwiftUI
  import Testing

  @testable import Textual

  @MainActor
  struct TextBuilderTests {
    @Test func renderingManyAttributedRunsDoesNotOverflowStack() {
      let renderer = ImageRenderer(
        content: TextFragment(Self.attributedStringWithManyRuns(count: 2_500))
          .frame(width: 320)
          .fixedSize(horizontal: false, vertical: true)
          .coordinateSpace(.textContainer)
      )
      renderer.proposedSize = .init(width: 320, height: 4_000)

      #expect(renderer.nsImage != nil)
    }

    private static func attributedStringWithManyRuns(count: Int) -> AttributedString {
      (0..<count).reduce(into: AttributedString()) { result, index in
        var fragment = AttributedString(index.isMultiple(of: 40) ? "\n" : "x")
        fragment.font = index.isMultiple(of: 2) ? .body.bold() : .body
        result += fragment
      }
    }
  }
#endif

#if os(iOS) || os(macOS)
  import SwiftUI
  import Testing

  @testable import Textual

  @MainActor
  struct TextCompositionTests {
    // 直接渲染构造完成的 Text，避免离屏渲染器只拿到 onChange 之前的占位空串。
    @Test func denseRunsRenderOnTheMainStack() throws {
      var source = AttributedString()
      for index in 0..<8_193 {
        var run = AttributedString(index.isMultiple(of: 40) ? "\n" : "x")
        run.foregroundColor = index.isMultiple(of: 2) ? .red : .blue
        source += run
      }
      #expect(source.runs.count == 8_193)
      let text = TextFragment<AttributedString>.TextBuilder(source, environment: .init()).text
      let renderer = ImageRenderer(content: text.font(.system(size: 12)).fixedSize())
      renderer.scale = 1
      let image = try #require(renderer.cgImage)
      #expect(image.height > 2_000)
    }
  }
#endif
