import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Returns the effective style of the rendered paragraph matching [text].
TextStyle renderedTextStyle(WidgetTester tester, Finder text) =>
    tester.renderObject<RenderParagraph>(text).text.style!;

/// Checks that a numeric style uses Geist with tabular digits enabled.
void expectTabularGeist(TextStyle style) {
  expect(style.fontFamily, 'Geist');
  expect(style.fontFeatures, contains(const FontFeature.tabularFigures()));
}
