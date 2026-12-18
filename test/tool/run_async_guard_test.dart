import 'dart:io';

import 'package:test/test.dart';

/// Widget test files outside `test/ui` that may call `tester.runAsync`
/// directly, each with the reason it needs the stock call.
const _allowed = <String, String>{
  'test/support/run_async_with_frames_test.dart':
      'shows that the stock call does not finish work only a frame can '
      'finish',
};

// Split so this file does not match its own checks.
const _bareCall =
    'tester.'
    'runAsync(';

/// A direct call on `tester`, with or without type arguments (nested ones
/// included), with any spacing or line breaks around the `.`, the type
/// arguments and the `(`.
final _directCall = RegExp(r'\btester\s*\.\s*runAsync\s*(<[\s\S]*?>\s*)?\(');

/// Marks a file that declares widget tests or takes a `WidgetTester`,
/// however the declaration is spaced.
final _widgetCode = RegExp(r'\btestWidgets\s*\(|\bWidgetTester\b');

/// Returns the paths in [sources] that call `tester.runAsync` directly where
/// the stock call can hang.
///
/// [sources] maps a path relative to the package root, with `/` separators,
/// to the file's text. Files under `test/ui` are skipped, because their
/// binding drives frames; so are files without widget tests or a
/// `WidgetTester`, and the paths in [allowed].
///
/// A call is `tester.runAsync`, with or without type arguments, however it
/// is spaced or wrapped. A tester under another name is not caught, and
/// review has to catch it.
List<String> bareRunAsyncCalls(
  Map<String, String> sources, {
  Map<String, String> allowed = _allowed,
}) => [
  for (final MapEntry(key: path, value: source) in sources.entries)
    if (!path.startsWith('test/ui/') &&
        !allowed.containsKey(path) &&
        _widgetCode.hasMatch(source) &&
        _directCall.hasMatch(source))
      path,
]..sort();

void main() {
  test('finds a direct call only in widget code outside test/ui', () {
    final found = bareRunAsyncCalls(
      {
        'test/maps/a_test.dart':
            "testWidgets('a', (tester) async {\n"
            '  await $_bareCall() async {});\n});',
        'test/support/helper.dart':
            'Future<void> f(WidgetTester tester) =>\n'
            '    $_bareCall() async {});',
        'test/application/support/widget_helper.dart':
            'Future<void> g(WidgetTester tester) =>\n'
            '    $_bareCall() async {});',
        'test/ui/b_test.dart':
            "testWidgets('b', (tester) async {\n"
            '  await $_bareCall() async {});\n});',
        'test/data/c_test.dart': "test('c', () => $_bareCall() async {}));",
        'test/maps/d_test.dart':
            "testWidgets('d', (tester) async {\n"
            '  await runAsyncWithFrames(tester, () async {});\n});',
        'test/maps/generic_test.dart':
            "testWidgets('g', (tester) async {\n"
            '  await tester.runAsync'
            '<int>(() async => 1);\n});',
        'test/maps/nested_generic_test.dart':
            "testWidgets('n', (tester) async {\n"
            '  await tester.runAsync'
            '<List<int>>(() async => [1]);\n'
            '  await tester.runAsync'
            '<Map<String, Object?>>(() async => {});\n});',
        'test/maps/spaced_declaration_test.dart':
            'void main() {\n'
            '  testWidgets\n'
            "    ('s', (tester) async {\n"
            '      await tester.runAsync'
            '(() async {});\n'
            '    });\n}',
        'test/maps/wrapped_test.dart':
            "testWidgets('w', (tester) async {\n"
            '  await tester\n'
            '      .runAsync'
            '(\n        () async {},\n      );\n});',
        'test/maps/other_name_test.dart':
            "testWidgets('o', (tester) async {\n"
            '  await mytester.runAsync'
            '(() async {});\n});',
        'test/maps/allowed_test.dart':
            "testWidgets('e', (tester) async {\n"
            '  await $_bareCall() async {});\n});',
      },
      allowed: const {'test/maps/allowed_test.dart': 'needs no frames'},
    );

    expect(found, [
      'test/application/support/widget_helper.dart',
      'test/maps/a_test.dart',
      'test/maps/generic_test.dart',
      'test/maps/nested_generic_test.dart',
      'test/maps/spaced_declaration_test.dart',
      'test/maps/wrapped_test.dart',
      'test/support/helper.dart',
    ]);
  });

  test('widget code outside test/ui calls runAsyncWithFrames', () {
    final sources = {
      for (final file in Directory('test').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          file.path.replaceAll(r'\', '/'): file.readAsStringSync(),
    };

    expect(
      bareRunAsyncCalls(sources),
      isEmpty,
      reason:
          'Outside test/ui the stock tester.runAsync pumps no frames and can '
          'hang on work a widget started. Call runAsyncWithFrames from '
          'test/support/frame_driving_binding.dart, or add the file to '
          '_allowed with the reason it needs the stock call.',
    );
  });
}
