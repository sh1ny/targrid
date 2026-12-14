import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/application/quest_view_input.dart';
import 'package:targrid/ui/ember/ember_tokens.dart';
import 'package:targrid/ui/quests/quest_canvas.dart';
import 'package:targrid/ui/quests/quest_tree_layout.dart';
import 'package:targrid/ui/quests/quest_visuals.dart';
import 'package:targrid_progress/targrid_progress.dart';

import '../../support/quest_test_rig.dart';
import 'quest_widget_harness.dart';

void main() {
  test('quest-tree: Long conditional links exceed dash work', () async {
    final h = QuestTestRig();
    addTearDown(h.close);
    final tasks = [
      quest('a'),
      quest(
        'b',
        prerequisites: [
          needs('a', [TaskStatus.failed]),
        ],
      ),
      quest(
        'c',
        prerequisites: [
          needs('a', [TaskStatus.failed]),
          needs('b', [TaskStatus.failed]),
        ],
      ),
    ];
    final view = QuestViewInput.fromTraderGroups(
      [
        QuestGraph(ProgressCatalog(tasks: tasks, stations: const []))
            .forTrader('therapist'),
      ],
      catalogOrder: {'a': 0, 'b': 1, 'c': 2},
    );
    QuestRoutedEdge shortcut(QuestChainLayout layout) => layout.edges
        .singleWhere((route) => route.edge.from == 'a' && route.edge.to == 'c');
    const baseWidth = 188.0;
    final baseline = shortcut(
      layoutTraderQuests(view, node: const Size(baseWidth, 44)),
    );
    final raw = Path()
      ..moveTo(
        baseline.segments.first.start.dx,
        baseline.segments.first.start.dy,
      );
    for (final segment in baseline.segments) {
      switch (segment) {
        case QuestCubicSegment(:final control1, :final control2, :final end):
          raw.cubicTo(
            control1.dx,
            control1.dy,
            control2.dx,
            control2.dy,
            end.dx,
            end.dy,
          );
        case QuestStraightSegment(:final end):
          raw.lineTo(end.dx, end.dy);
      }
    }
    // Only the middle slot changes width; gutter paths keep their shape.
    final width =
        baseWidth + (16380 * 9 - 2) - raw.computeMetrics().single.length;
    final chain = layoutTraderQuests(view, node: Size(width, 44));
    final ab = chain.edges.singleWhere((route) => route.edge.to == 'b');
    final ac = shortcut(chain);
    final bc = chain.edges.singleWhere((route) => route.edge.from == 'b');
    List<Path> strokes(List<QuestRoutedEdge> routes) {
      final canvas = _Strokes();
      QuestGraphEdges(
        QuestEdgePaths(routes),
        h.quests,
        EmberColors.dark,
      ).paint(canvas, chain.size);
      return canvas.paths;
    }

    expect(strokes([ac]).single.computeMetrics().length, greaterThan(16376));
    final routes = strokes([ab, ac, bc]);
    expect(routes, hasLength(3));
    expect(routes[0].computeMetrics().length, greaterThan(1));
    expect(routes[2].computeMetrics().length, greaterThan(1));
    final solid = routes[1].computeMetrics().single;
    expect(
      (solid.getTangentForOffset(0)!.position - ac.segments.first.start)
          .distance,
      lessThan(.05),
    );
    expect(
      (solid.getTangentForOffset(solid.length)!.position - ac.segments.last.end)
          .distance,
      lessThan(.05),
    );
  });
  test('conditional routes consume whole dash strokes within the budget', () {
    final route = Path()..lineTo(18, 0);
    final fitting = boundedQuestDashes(route, on: 5, off: 4, limit: 2)!;
    final pieces = fitting.path.computeMetrics().toList();
    expect(fitting.pieces, 2);
    expect(pieces.map((piece) => piece.length), [5, 5]);
    expect(pieces[1].getTangentForOffset(0)!.position, const Offset(9, 0));
    expect(boundedQuestDashes(route, on: 5, off: 4, limit: 1), isNull);
  });
}

class _Strokes implements Canvas {
  final paths = <Path>[];

  @override
  void drawPath(Path path, Paint paint) {
    if (paint.style == PaintingStyle.stroke) paths.add(path);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
