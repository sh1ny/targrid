import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:targrid/application/picture_cache.dart';
import 'package:targrid/domain/local_progress.dart';
import 'package:targrid/ui/item_icon.dart' show readyItemIconKey;
import 'package:targrid/ui/quests/quests_screen.dart' show QuestView;
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/collector_fixture.dart';
import '../../support/fake_item_icon_cache.dart';
import '../../support/m1_widget_harness.dart';
import '../../support/pump_async.dart';
import '../../support/quest_list_fixtures.dart';
import '../../support/quest_shell_fixture.dart';
import '../../support/real_fonts.dart';
import 'quest_widget_harness.dart';

const _first =
    'Alpha field-repair case with the sealed calibration tools, pressure gauges, replacement couplings and the issue inventory log';
const _second =
    'Beta expedition container with the original optical alignment certificate, transport brackets and replacement mounting hardware';
const _captureDir = String.fromEnvironment('COLLECTOR_EVIDENCE_DIR');

Finder _key(String key) => find.byKey(ValueKey(key));
Finder _row(String id) => _key('collector-row-$id');

Future<void> _capture(WidgetTester tester, Size size, String name) async {
  if (_captureDir.isEmpty) return;
  final layer = tester.binding.renderViews.single.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final directory = await Directory(_captureDir).create(recursive: true);
    final image = await layer.toImage(Offset.zero & size, pixelRatio: 1);
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File('${directory.path}/$name.png').writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
    } finally {
      image.dispose();
    }
  });
}

// Tiny original fixture pictures, loaded through the same file image path
// as cached item artwork. No catalog artwork downloads or profile access.
Future<void> _showPictures(
  WidgetTester tester,
  FakeItemIconCache cache,
  List<String> ids,
) async {
  final scratch = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('targrid-collector-evidence-'),
  ))!;
  addTearDown(() => scratch.delete(recursive: true));
  await tester.runAsync(() async {
    for (final (index, id) in ids.indexed) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final paint = Paint();
      void rect(Rect rect, int color, [double radius = 3]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(radius)),
          paint..color = Color(color),
        );
      }

      if (index < 2) {
        final body = index == 0 ? 0xFF8F895C : 0xFF5C7C92;
        rect(const Rect.fromLTWH(20, 7, 24, 17), 0xFF302C25);
        rect(const Rect.fromLTWH(4, 17, 56, 38), 0xFF302C25, 6);
        rect(const Rect.fromLTWH(7, 20, 50, 30), body);
        rect(const Rect.fromLTWH(7, 28, 50, 3), 0xFF302C25, 0);
        rect(const Rect.fromLTWH(14, 25, 7, 12), 0xFFDDD2AA, 1);
        rect(const Rect.fromLTWH(43, 25, 7, 12), 0xFFDDD2AA, 1);
      } else {
        rect(const Rect.fromLTWH(27, 1, 10, 14), 0xFFAC8041);
        const center = Offset(32, 34);
        canvas.drawCircle(center, 27, paint..color = const Color(0xFFAD8240));
        canvas.drawCircle(center, 22, paint..color = const Color(0xFFDFD8BA));
        canvas.drawPath(
          Path()
            ..moveTo(41, 18)
            ..lineTo(35, 38)
            ..lineTo(21, 48)
            ..lineTo(29, 30)
            ..close(),
          paint..color = const Color(0xFF9C442F),
        );
      }
      final picture = recorder.endRecording();
      final image = await picture.toImage(64, 64);
      picture.dispose();
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      image.dispose();
      final file = await File('${scratch.path}/$id.png').writeAsBytes(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      cache.leasesFor(id).last.value = ReadyPicture(file);
    }
    await tester.pump();
    for (final id in ids) {
      final element = tester.element(
        find.descendant(of: _row(id), matching: find.byType(Image)),
      );
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pumpAndSettle();
  expect(find.byKey(readyItemIconKey).hitTestable(), findsNWidgets(ids.length));
}

void main() {
  for (final (size, theme, level) in [
    (const Size(960, 920), Brightness.light, null),
    (const Size(1920, 1080), Brightness.dark, 34),
  ]) {
    testWidgets(
      'Collector rows wrap and scroll at ${size.width.toInt()} in ${theme.name}',
      (tester) async {
        await tester.runAsync(() async {
          await loadRealFonts();
          if (_captureDir.isNotEmpty) {
            await (FontLoader('MaterialIcons')
                  ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
                .load();
          }
        });
        tester.platformDispatcher.platformBrightnessTestValue = theme;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final pictures = FakeItemIconCache();
        final shell = await pumpM1(tester, size: size, itemIcons: pictures);
        const firstId = 'collector-alpha';
        const secondId = 'collector-beta';
        const compassId = 'collector-compass';
        final items = [
          collectorItem(firstId, _first),
          collectorItem(secondId, _second),
          collectorItem(compassId, 'Brass survey compass'),
          collectorItem('collector-dial', 'Enamel instrument dial'),
          for (var index = 0; index < 39; index++)
            collectorItem(
              'collector-extra-$index',
              'Field notebook ${index.toString().padLeft(2, '0')}',
            ),
          collectorItem('collector-kit', 'Wool repair kit'),
        ];
        final wide = level != null;
        await installQuestCatalog(
          tester,
          shell,
          collectorSnapshot(
            items: items,
            otherTasks: [
              for (final (id, name) in [
                ('ready', 'Check the reserve'),
                ('active', 'Trace the shipment'),
                ('done', 'Clear the gate'),
              ])
                listQuest(id, name: name, trader: 'fence', kappa: true),
              listQuest(
                'blocked-level',
                name: 'Secure the manifest',
                trader: 'fence',
                kappa: true,
                level: 45,
              ),
              listQuest(
                'blocked-quest',
                name: 'File the report',
                trader: 'fence',
                kappa: true,
                prerequisites: [needs('active')],
              ),
              listQuest(
                'blocked-trader',
                name: 'Recover the gauges',
                trader: 'fence',
                kappa: true,
                traderRequirements: const [
                  TraderRequirement(
                    traderId: 'fence',
                    type: TraderRequirementType.level,
                    comparison: Comparison.atLeast,
                    value: 2,
                  ),
                ],
              ),
            ],
          ),
        );
        await pumpUntilComplete(tester, () async {
          final progress = shell.services.manualProgress;
          await progress.setTaskState('done', ProgressTaskStatus.finished);
          await progress.setTaskState('active', ProgressTaskStatus.started);
          if (level != null) {
            await progress.setLevel('$level');
            await progress.setLoyalty('fence', 1);
          }
          await progress.setObjectiveComplete('$compassId-hand-in', false);
          await shell.services.localProgress.settled;
        });
        await tester.tap(_key('nav-quests'));
        await tester.pumpAndSettle();
        await chooseQuestView(tester, QuestView.progress);
        final toggle = _key('collector-toggle');
        expect(Theme.of(tester.element(toggle)).brightness, theme);
        expect(
          find.text(level == null ? 'Level: Unknown' : 'Level $level'),
          findsOneWidget,
        );
        expect(find.text('Prerequisite quests'), findsOneWidget);
        expect(
          find.text(
            level == null ? 'Player level unchecked' : 'Need a higher level',
          ),
          findsOneWidget,
        );
        expect(find.text('Show the path'), findsNothing);
        expect(
          find.text('Requirements unavailable for this mode'),
          findsOneWidget,
        );
        expect(_row(firstId), findsNothing);
        await _capture(tester, size, 'progress-${size.width.toInt()}-closed');

        await tester.tap(toggle);
        await tester.pumpAndSettle();
        if (wide) {
          final kappa = tester.getRect(_key('quest-progress-card-Kappa'));
          final lightkeeper = tester.getRect(
            _key('quest-progress-card-Lightkeeper'),
          );
          expect(kappa.top, lightkeeper.top);
          expect(kappa.bottom, lightkeeper.bottom);
          expect(kappa.right, lessThan(lightkeeper.left));
        }
        List<Rect> bounds() => [
          for (final item in items) tester.getRect(_row(item.id)),
        ];
        final original = bounds();
        for (final (index, name) in [
          _first,
          _second,
          'Brass survey compass',
        ].indexed) {
          await tester.tap(find.text(name));
          await pumpUntilComplete(
            tester,
            () => shell.services.localProgress.settled,
          );
          await tester.pumpAndSettle();
          expect(find.text('${index + 1} of 44'), findsOneWidget);
          expect(bounds(), original);
        }
        expect(_key('collector-undo-$compassId').hitTestable(), findsOneWidget);
        expect(_key('collector-undo-$firstId'), findsNothing);
        expect(_key('collector-undo-$secondId'), findsNothing);
        if (_captureDir.isNotEmpty) {
          await _showPictures(tester, pictures, [firstId, secondId, compassId]);
          expect(bounds(), original);
        }
        final first = tester.getRect(_row(firstId));
        final second = tester.getRect(_row(secondId));
        if (wide) {
          expect(second.top, first.top);
          expect(second.left, greaterThanOrEqualTo(first.right));
        } else {
          expect(second.left, first.left);
          expect(second.top, greaterThanOrEqualTo(first.bottom));
        }
        for (final (text, rect) in [(_first, first), (_second, second)]) {
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(text),
              matching: find.byType(RichText),
            ),
          );
          final boxes = paragraph.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: text.length),
          );
          expect(boxes.length, greaterThan(1));
          expect(
            tester.getRect(find.text(text)).right,
            lessThanOrEqualTo(rect.right),
          );
          expect(
            paragraph.getBoxesForSelection(
              TextSelection(
                baseOffset: text.length - 1,
                extentOffset: text.length,
              ),
            ),
            isNotEmpty,
          );
        }
        final compact = tester.getSize(_row('collector-dial')).height;
        expect(compact, inInclusiveRange(44, 48));
        expect(find.text('Hand-in: Unknown'), findsNothing);
        expect(
          find
              .text(
                "Hand-ins are unknown unless you recorded them. "
                "The game logs don't include them.",
              )
              .hitTestable(),
          findsOneWidget,
        );
        expect(
          find.text('Hand-in: Recorded incomplete').hitTestable(),
          findsOneWidget,
        );
        await _capture(tester, size, 'progress-${size.width.toInt()}-open');

        final scroll = find.descendant(
          of: _key('quest-progress-scroll'),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          _row('collector-kit').hitTestable(),
          190,
          scrollable: scroll,
        );
        await tester.pumpAndSettle();
        expect(find.text('Wool repair kit').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
