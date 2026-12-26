import 'dart:typed_data';

import 'package:targrid/domain/catalog.dart';
import 'package:targrid/domain/title_matching.dart';
import 'package:flutter_test/flutter_test.dart';

/// Rounds [x] to the nearest single-precision value, as the matcher does.
double f32(double x) => (Float32List(1)..[0] = x)[0];

/// The largest single-precision value below [x].
double f32Below(double x) {
  final cell = Float32List(1)..[0] = x;
  final bits = Uint32List.view(cell.buffer);
  bits[0] -= 1;
  return cell[0];
}

/// One catalog entry. [normalized] defaults to the kebab-cased [name]; use
/// it to give the primary matcher a different string than the raw name.
CatalogItem item(String id, String name, {String? normalized}) => CatalogItem(
  id: id,
  name: name,
  normalizedName:
      normalized ?? name.toLowerCase().replaceAll(RegExp(r'\s+'), '-'),
);

CatalogSnapshot snapshot(
  List<CatalogItem> items, {
  GameMode mode = GameMode.pvp,
  String revision = 'r1',
}) => CatalogSnapshot(
  mode: mode,
  revision: revision,
  observedAt: DateTime.utc(2026, 1, 1),
  items: {for (final i in items) i.id: i},
  traders: const {},
  requirements: const [],
);

TitleMatch match(
  List<CatalogItem> items,
  String text, {
  GameMode mode = GameMode.pvp,
}) => matchTitle(TitleMatchIndex.build(snapshot(items)), text, mode);

/// [text] with its first [n] characters replaced by `b`, so that its
/// Levenshtein distance from [text] is exactly [n] (for text of `a`s).
String edited(String text, int n) => 'b' * n + text.substring(n);

TitleRejected rejected(TitleMatch m) => switch (m) {
  TitleRejected() => m,
  TitleAccepted() => fail('expected a rejection, got $m'),
};

TitleAccepted accepted(TitleMatch m) => switch (m) {
  TitleAccepted() => m,
  TitleRejected(:final reason) => fail('expected acceptance, got $reason'),
};

/// Plain dynamic-programming Levenshtein distance over runes.
int referenceDistance(List<int> a, List<int> b) {
  var prev = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final sub = prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1);
      final best = [
        sub,
        prev[j] + 1,
        cur[j - 1] + 1,
      ].reduce((x, y) => x < y ? x : y);
      cur[j] = best;
    }
    prev = cur;
  }
  return prev.last;
}

double _ratio(List<int> a, List<int> b) {
  final longer = a.length > b.length ? a.length : b.length;
  return longer == 0 ? 1.0 : 1 - referenceDistance(a, b) / longer;
}

/// Spec formula: the better of plain and space-free similarity.
double referenceSimilarity(String a, String b) {
  final ra = a.runes.toList(), rb = b.runes.toList();
  final plain = _ratio(ra, rb);
  final compact = _ratio(
    ra.where((c) => c != 0x20).toList(),
    rb.where((c) => c != 0x20).toList(),
  );
  return plain > compact ? plain : compact;
}

void main() {
  group('normalisation', () {
    test('normalise folds punctuation and spacing', () {
      expect(normaliseTitle('SR-2M 9x21 (20 pcs)'), 'sr 2m 9x21 20 pcs');
    });

    test('normalise applies NFKC to full-width text', () {
      expect(normaliseTitle('ＡＫ－７４'), 'ak 74');
    });

    test('normalise of separators only is empty', () {
      expect(normaliseTitle('  - . ( ) !  '), '');
    });
  });

  group('index', () {
    test('index results report snapshot mode and revision', () {
      final index = TitleMatchIndex.build(
        snapshot(
          [item('a1', 'Gas analyzer')],
          mode: GameMode.pve,
          revision: 'r42',
        ),
      );
      for (final text in ['Gas analyzer', 'ak', 'Subject Search', 'qqqqqqqq']) {
        final m = matchTitle(index, text, GameMode.pve);
        expect(m.mode, GameMode.pve, reason: text);
        expect(m.revision, 'r42', reason: text);
      }
    });

    test('kebab-case normalizedName becomes spaced candidate', () {
      final m = match([
        item('k1', 'Salewa FAK', normalized: 'salewa-first-aid-kit'),
      ], 'Salewa first aid kit');
      final a = accepted(m);
      expect(a.bestId, 'k1');
      expect(a.bestScore, 1.0);
    });

    test('empty catalog rejects emptyCatalog', () {
      expect(
        rejected(match(const [], 'Gas analyzer')).reason,
        TitleRejectReason.emptyCatalog,
      );
    });

    test('a different mode rejects catalogModeMismatch', () {
      final m = match(
        [item('a1', 'Gas analyzer')],
        'Gas analyzer',
        mode: GameMode.pve,
      );
      expect(rejected(m).reason, TitleRejectReason.catalogModeMismatch);
      expect(m.bestId, isNull);
    });
  });

  group('similarity', () {
    test('compact similarity ignores spaces', () {
      expect(titleSimilarity('comtac ii', 'comtacii'), 1.0);
    });

    test('one substitution in six scores 5/6', () {
      expect(titleSimilarity('salewa', 'salewo'), f32(1 - 1 / 6));
    });

    test('two empty strings are fully similar', () {
      expect(titleSimilarity('', ''), 1.0);
    });
  });

  group('pre-match rejection', () {
    test('normalised length 3 is matched', () {
      final m = match([item('m1', 'M4A')], 'm4a');
      expect(accepted(m).bestId, 'm1');
    });

    test('normalised length 2 rejects titleTooShort', () {
      final m = match([item('a1', 'AK')], 'AK');
      expect(rejected(m).reason, TitleRejectReason.titleTooShort);
    });

    test('localised chrome labels reject uiChrome', () {
      const labels = [
        'Subject Search',
        'поиск предмета',
        'rechercher un objet',
        'buscar objeto',
        'procurar item',
        'cerca oggetto',
        'szukaj przedmiotu',
        '搜索物品',
        '아이템 검색',
        'アイテム検索',
      ];
      final index = TitleMatchIndex.build(
        snapshot([item('s1', 'Search kit'), item('s2', 'subject search')]),
      );
      for (final label in labels) {
        expect(
          rejected(matchTitle(index, label, GameMode.pvp)).reason,
          TitleRejectReason.uiChrome,
          reason: label,
        );
      }
    });
  });

  group('best and runner-up', () {
    test(
      'duplicate normalised names keep the smaller id and skip runner-up',
      () {
        final m = rejected(
          match([
            item('b2', 'Gas analyzer'),
            item('a1', 'Gas analyzer'),
          ], 'Gas analyzer'),
        );
        expect(m.reason, TitleRejectReason.ambiguous);
        expect(m.bestId, 'a1');
        expect(m.bestScore, 1.0);
        expect(m.runnerUpId, isNull);
      },
    );

    test('same display name items follow the best, runner-up unchanged', () {
      final m = rejected(
        match([
          item('b2', 'Gas analyzer'),
          item('a1', 'Gas analyzer'),
          item('c3', 'Gas mask'),
        ], 'Gas analyzer'),
      );
      expect(m.bestId, 'a1');
      expect(m.runnerUpId, 'c3');
      expect(m.candidates.map((c) => c.id), ['a1', 'b2', 'c3']);
    });

    test('distinct names at equal score give margin 0', () {
      final m = rejected(
        match([
          item('x1', 'one', normalized: 'bbaaaaaaaa'),
          item('x2', 'two', normalized: 'aaaaaaaabb'),
        ], 'aaaaaaaaaa'),
      );
      expect(m.bestScore, f32(0.8));
      expect(m.runnerUpScore, f32(0.8));
      expect(m.margin, 0.0);
      expect(m.reason, TitleRejectReason.ambiguous);
    });
  });

  group('shared display names', () {
    test('Weapon case variants are ambiguous', () {
      final m = rejected(
        match([
          item('w1', 'Weapon case', normalized: 'weapon-case'),
          item('w2', 'Weapon case', normalized: 'weapon-case-1'),
        ], 'Weaponcase'),
      );
      expect(m.reason, TitleRejectReason.ambiguous);
      expect(m.bestId, 'w1');
      expect(m.runnerUpId, 'w2');
      expect(m.margin, greaterThanOrEqualTo(recognitionGates.margin));
    });

    test('equal normalised names sharing a display name are ambiguous', () {
      final m = rejected(
        match([
          item('b2', 'Gas analyzer'),
          item('a1', 'Gas analyzer'),
        ], 'Gas analyzer'),
      );
      expect(m.reason, TitleRejectReason.ambiguous);
      expect(m.bestId, 'a1');
      expect(m.runnerUpId, isNull);
    });

    test('a unique display name is accepted as before', () {
      final m = accepted(
        match([
          item('i1', 'Item case'),
          item('w1', 'Weapon case'),
        ], 'Weapon case'),
      );
      expect(m.bestId, 'w1');
    });

    test('a shared name below the gate stays belowSimilarity', () {
      final m = rejected(
        match([
          item('x1', 'one', normalized: 'bbbbbaaaaa'),
          item('x2', 'one', normalized: 'bbbbbaaaaa-1'),
        ], 'aaaaaaaaaa'),
      );
      expect(m.bestScore, f32(0.5));
      expect(m.reason, TitleRejectReason.belowSimilarity);
    });
  });

  group('candidates', () {
    test('candidates are the top five distinct names, best then runner-up '
        'first', () {
      final title = 'a' * 10;
      // Edit distance n from the title gives a strictly falling score; the
      // IDs are out of order so that ranking by score, not ID, is proved.
      const ids = ['e', 'a', 'g', 'c', 'f', 'b', 'd'];
      final m = match([
        for (var n = 0; n < ids.length; n++)
          item(ids[n], edited(title, n), normalized: edited(title, n)),
      ], title);
      expect(m.candidates.map((c) => c.id), ['e', 'a', 'g', 'c', 'f']);
      final scores = [for (final c in m.candidates) c.score];
      expect(
        scores,
        orderedEquals([...scores]..sort((a, b) => b.compareTo(a))),
      );
      expect(scores.toSet(), hasLength(5));
      expect(m.candidates.first.id, m.bestId);
      expect(m.candidates.first.score, m.bestScore);
      expect(m.candidates[1].id, m.runnerUpId);
      expect(m.candidates[1].score, m.runnerUpScore);
      expect(
        () => m.candidates.add(m.candidates.first),
        throwsUnsupportedError,
      );
    });

    test('duplicate normalised names appear once in the candidates', () {
      final m = match([
        item('b2', 'Gas Analyzer (old)', normalized: 'gas analyzer'),
        item('a1', 'Gas analyzer', normalized: 'gas analyzer'),
        item('c3', 'Gas mask'),
      ], 'Gas analyzer');
      expect(m.candidates.map((c) => c.id), ['a1', 'c3']);
    });

    test('same-name variants lead the candidates', () {
      // The variant with the smaller ID is the slug with the suffix.
      final m = rejected(
        match([
          item('v1', 'Weapon case', normalized: 'weapon-case-1'),
          item('v2', 'Weapon case', normalized: 'weapon-case'),
          item('v3', 'Item case'),
        ], 'Weapon case'),
      );
      expect(m.candidates.map((c) => c.id), ['v2', 'v1', 'v3']);
      expect(m.candidates[0].score, 1.0);
      expect(m.candidates[1].score, closeTo(0.909, 0.001));
      expect(
        m.candidates[2].score,
        f32(referenceSimilarity('weapon case', 'item case')),
      );
      expect(m.runnerUpId, 'v1');
    });

    test('a 50-item same-name group lists the best and four by id', () {
      final m = rejected(
        match([
          for (var n = 0; n < 50; n++)
            item(
              'g${n.toString().padLeft(2, '0')}',
              'Weapon case',
              // The last ID holds the base slug and so is the best.
              normalized: n == 49 ? 'weapon-case' : 'weapon-case-$n',
            ),
          item('z1', 'Item case'),
        ], 'Weapon case'),
      );
      expect(m.bestId, 'g49');
      expect(m.candidates.map((c) => c.id), [
        'g49',
        'g00',
        'g01',
        'g02',
        'g03',
      ]);
    });

    test('a two-item index gives two candidates', () {
      final m = match([
        item('a1', 'Gas analyzer'),
        item('c3', 'Gas mask'),
      ], 'Gas analyzer');
      expect(m.candidates, hasLength(2));
    });

    test('results rejected before scoring carry no candidates', () {
      final items = [item('a1', 'Gas analyzer'), item('c3', 'Gas mask')];
      final results = [
        match(items, 'AK'),
        match(items, 'Subject Search'),
        match(const [], 'Gas analyzer'),
        match(items, 'Gas analyzer', mode: GameMode.pve),
      ];
      expect(
        [for (final m in results) rejected(m).reason],
        [
          TitleRejectReason.titleTooShort,
          TitleRejectReason.uiChrome,
          TitleRejectReason.emptyCatalog,
          TitleRejectReason.catalogModeMismatch,
        ],
      );
      for (final m in results) {
        expect(m.candidates, isEmpty);
      }
    });

    test('quantity restriction limits the candidates', () {
      final m = match([
        item('p20', 'Ammo pack (20 pcs)'),
        item('p200', 'Ammo pack (200 pcs)'),
        item('q200', 'Ammo box (200 pcs)'),
        item('p30', 'Ammo pack (30 pcs)'),
      ], 'Ammo pack (200 pcs)');
      expect(m.candidates.map((c) => c.id), ['p200', 'q200']);
    });
  });

  group('single precision', () {
    test('float32 margin of 0.95 vs 0.90 is accepted at the gate', () {
      final title = 'a' * 20;
      final m = accepted(
        match([
          // Primary best (.95); the confirming matcher prefers m2.
          item('m1', 'q' * 20, normalized: edited(title, 1)),
          item('m2', title, normalized: edited(title, 2)),
        ], title),
      );
      final margin = f32(f32(0.95) - f32(0.90));
      expect(margin, closeTo(0.0500000119, 1e-9));
      expect(m.bestId, 'm1');
      expect(m.runnerUpId, 'm2');
      expect(m.margin, margin);
      expect(m.margin >= recognitionGates.margin, isTrue);
      expect(m.confirmedBy?.id, 'm2');
    });

    test('float32 margin one ulp below .05 goes to the near-tie rule', () {
      final below = f32Below(recognitionGates.margin);
      expect(below < recognitionGates.margin, isTrue);
      expect(
        gateRejection(
          bestScore: 0.95,
          margin: below,
          confirmationConfidence: null,
          quantityAgrees: false,
        ),
        TitleRejectReason.ambiguous,
      );
      expect(
        gateRejection(
          bestScore: 0.95,
          margin: below,
          confirmationConfidence: 0.7,
          quantityAgrees: false,
        ),
        isNull,
      );
    });

    test('gates are stored as single-precision values', () {
      expect(recognitionGates.markerScore, f32(0.82));
      expect(recognitionGates.similarity, f32(0.55));
      expect(recognitionGates.margin, f32(0.05));
      expect(recognitionGates.closeMargin, f32(0.03));
      expect(recognitionGates.chromeSimilarity, f32(0.85));
      expect(recognitionGates.minTitleLength, 3);
      expect(recognitionGates.minQuantity, 10);
      expect(recognitionGates.quantityCap, 100000);
    });
  });

  group('acceptance gates', () {
    test('similarity .90 over .60 is accepted with margin .30', () {
      final title = 'a' * 10;
      final m = accepted(
        match([
          item('c1', 'zzz', normalized: edited(title, 1)),
          item('c2', 'yyy', normalized: edited(title, 4)),
        ], title),
      );
      expect(m.bestId, 'c1');
      expect(m.bestScore, f32(0.9));
      expect(m.runnerUpScore, f32(0.6));
      expect(m.margin, singleMargin(0.9, 0.6));
      expect(m.margin, closeTo(0.3, 1e-6));
    });

    test('similarity .5499 rejects belowSimilarity', () {
      expect(
        gateRejection(
          bestScore: 0.5499,
          margin: singleMargin(0.5499, 0),
          confirmationConfidence: 1.0,
          quantityAgrees: true,
        ),
        TitleRejectReason.belowSimilarity,
      );
      // End to end around the gate: 11/20 is accepted, 10/20 is not.
      final title = 'a' * 20;
      expect(
        accepted(
          match([item('g1', 'zzz', normalized: edited(title, 9))], title),
        ).bestScore,
        f32(0.55),
      );
      final low = rejected(
        match([item('g1', 'zzz', normalized: edited(title, 10))], title),
      );
      expect(low.reason, TitleRejectReason.belowSimilarity);
      expect(low.bestScore, f32(0.5));
    });

    test('margin .0499 without confirmation rejects ambiguous', () {
      expect(
        gateRejection(
          bestScore: 0.80,
          margin: singleMargin(0.80, 0.7501),
          confirmationConfidence: null,
          quantityAgrees: false,
        ),
        TitleRejectReason.ambiguous,
      );
      expect(singleMargin(0.80, 0.7501), closeTo(0.0499, 1e-6));
      // End to end: .80 over .76 with the confirming matcher on the runner-up.
      final title = 'a' * 25;
      final m = rejected(
        match([
          item('t1', 'q' * 25, normalized: edited(title, 5)),
          item('t2', title, normalized: edited(title, 6)),
        ], title),
      );
      expect(m.reason, TitleRejectReason.ambiguous);
      expect(m.margin, singleMargin(0.8, 0.76));
    });

    test('margin .04 with confirmation is accepted', () {
      expect(
        gateRejection(
          bestScore: 0.80,
          margin: singleMargin(0.80, 0.76),
          confirmationConfidence: 0.70,
          quantityAgrees: false,
        ),
        isNull,
      );
      final title = 'a' * 25;
      final m = accepted(
        match([
          item('t1', edited(title, 5), normalized: edited(title, 5)),
          item('t2', edited(title, 6), normalized: edited(title, 6)),
        ], title),
      );
      expect(m.bestId, 't1');
      expect(m.confirmedBy?.id, 't1');
      expect(m.confirmedBy?.confidence, f32(0.8));
    });

    test('margin .01 with confirmation and quantity 20 is accepted', () {
      final title = '${'a' * 97} 20';
      final names = [
        '${edited('a' * 97, 20)} 20',
        '${edited('a' * 97, 21)} 20',
      ];
      expect(
        gateRejection(
          bestScore: 0.80,
          margin: singleMargin(0.80, 0.79),
          confirmationConfidence: 0.80,
          quantityAgrees: true,
        ),
        isNull,
      );
      final m = accepted(
        match([item('q1', names[0]), item('q2', names[1])], title),
      );
      expect(m.bestId, 'q1');
      expect(m.margin, singleMargin(0.8, 0.79));
      expect(m.margin < recognitionGates.closeMargin, isTrue);
    });

    test('margin .01 without quantity rejects ambiguous', () {
      final title = 'a' * 100;
      final m = rejected(
        match([
          item('q1', edited(title, 20)),
          item('q2', edited(title, 21)),
        ], title),
      );
      expect(m.reason, TitleRejectReason.ambiguous);
      expect(m.confirmedBy?.id, 'q1');
      expect(
        gateRejection(
          bestScore: 0.80,
          margin: singleMargin(0.80, 0.79),
          confirmationConfidence: 0.80,
          quantityAgrees: false,
        ),
        TitleRejectReason.ambiguous,
      );
    });
  });

  group('confirming matcher', () {
    test('confirming matcher picks the exact raw name', () {
      final index = TitleMatchIndex.build(
        snapshot([
          item('g1', 'Grizzly medical kit'),
          item('s1', 'Salewa first aid kit'),
        ]),
      );
      final c = confirmTitle(index, ' Salewa first aid kit ');
      expect(c?.id, 's1');
      expect(c?.confidence, 1.0);
    });

    test('confirming matcher reports none within .85 of chrome', () {
      final index = TitleMatchIndex.build(
        snapshot([item('c1', 'Subject Serch')]),
      );
      expect(confirmTitle(index, 'Subject Serch'), isNull);
      expect(confirmTitle(index, 'Subject Search'), isNull);
    });

    test('an upper-case Cyrillic near-chrome title reports none', () {
      // One edit from "поиск предмета"; its capitals О, С, К, Р and Е have
      // Latin look-alikes, which must not hide it from the chrome check.
      final index = TitleMatchIndex.build(
        snapshot([item('r1', 'ПОИСК ПРЕДМЕТX')]),
      );
      expect(confirmTitle(index, 'ПОИСК ПРЕДМЕТX'), isNull);
    });

    test('confirming matcher maps Cyrillic capitals to Latin', () {
      // U+0410 and U+041A look like Latin A and K.
      final index = TitleMatchIndex.build(snapshot([item('k1', 'AK-74N')]));
      final c = confirmTitle(index, 'АК-74N');
      expect(c?.id, 'k1');
      expect(c?.confidence, 1.0);
      final mapped = TitleMatchIndex.build(snapshot([item('k2', 'АК-74N')]));
      expect(confirmTitle(mapped, 'ak-74n')?.confidence, 1.0);
    });
  });

  group('quantity', () {
    test('i2@ reads as quantity 120', () {
      expect(parseTitleQuantity('5.56x45 (i2@ pcs)'), 120);
    });

    test('quantity token edge cases', () {
      expect(parseTitleQuantity('no digits'), isNull);
      expect(parseTitleQuantity('ammo (l5 pcs)'), 15);
      expect(parseTitleQuantity('ammo 12 x 30'), 30);
      expect(parseTitleQuantity('ammo 99999999'), 999999);
      expect(parseTitleQuantity('ammo 1234567890'), 123456);
    });

    test('quantity 200 restricts to the 200 pcs variant', () {
      final m = accepted(
        match([
          // Scores 1.0 against the title but names a 20 pcs variant.
          item('p20', 'Ammo pack (20 pcs)', normalized: 'ammo-pack-200-pcs'),
          item('p200', 'Ammo pack (200 pcs)', normalized: 'ammo-pack-200-pc'),
        ], 'Ammo pack (200 pcs)'),
      );
      expect(m.bestId, 'p200');
      expect(m.runnerUpId, isNull);
    });

    test('quantity without a matching candidate applies no restriction', () {
      final m = match([
        item('p20', 'Ammo pack (20 pcs)'),
        item('p200', 'Ammo pack (200 pcs)'),
      ], 'Ammo pack (2000 pcs)');
      expect(m.bestId, 'p200');
      expect(m.runnerUpId, 'p20');
    });
  });

  group('bit-parallel distance', () {
    test('matches the reference distance on pseudo-random strings', () {
      var seed = 12345;
      int next(int n) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        return seed % n;
      }

      String word(int maxLen) => String.fromCharCodes([
        for (var i = 0, n = next(maxLen + 1); i < n; i++)
          [97, 98, 99, 32, 0x439, 0x4e2d][next(6)],
      ]);
      for (var i = 0; i < 400; i++) {
        final a = word(i.isEven ? 30 : 90);
        final b = word(i.isEven ? 30 : 90);
        expect(
          titleSimilarity(a, b),
          f32(referenceSimilarity(a, b)),
          reason: '"$a" vs "$b"',
        );
      }
    });
  });
  group('outcome ranking', () {
    final index = TitleMatchIndex.build(
      snapshot([
        item('a1', 'Gas analyzer'),
        item('k1', 'Salewa first aid kit'),
        item('h1', 'Comtac headset'),
      ]),
    );

    RankableEvidence<String> entry(
      String evidence,
      String text, {
      double marker = 0.9,
      int order = 0,
      bool emptyRegion = false,
    }) => RankableEvidence<String>(
      evidence: evidence,
      markerScore: marker,
      text: text,
      emptyTitleRegion: emptyRegion,
      peakOrder: order,
    );

    RecognitionResultInput<String> result(
      List<RankableEvidence<String>> entries, {
      double? best,
    }) =>
        RecognitionResultInput<String>(entries: entries, bestMarkerScore: best);

    RecognitionOutcome<String> rank(
      RecognitionResultInput<String> targeted, {
      RecognitionResultInput<String>? fallback,
      TitleMatchIndex? using,
      GameMode mode = GameMode.pvp,
    }) => rankOutcome<String>(
      using ?? index,
      targeted: targeted,
      fallback: fallback,
      mode: mode,
    );

    OutcomeAccepted<String> won(RecognitionOutcome<String> o) => switch (o) {
      OutcomeAccepted<String>() => o,
      OutcomeRejected<String>(:final reason) => fail('rejected: $reason'),
    };

    OutcomeRejected<String> lost(RecognitionOutcome<String> o) => switch (o) {
      OutcomeRejected<String>() => o,
      OutcomeAccepted<String>() => fail('expected a rejection'),
    };

    test('accepted targeted evidence wins without consulting fallback', () {
      // The fallback holds an exact match that would outrank the targeted
      // near match if it were ranked.
      final o = won(
        rank(
          result([entry('targeted', 'Gas analyzr', marker: 0.85)]),
          fallback: result([
            entry('fallback', 'Salewa first aid kit', marker: 0.99),
          ]),
        ),
      );
      expect(o.evidence, 'targeted');
      expect(o.match.bestId, 'a1');
    });

    test('best targeted entry wins over a higher-marker unaccepted one '
        'without fallback', () {
      // The fallback exact match would outrank the accepted near match if it
      // were ranked.
      final o = won(
        rank(
          result([
            entry('unaccepted', 'qqqqqqqq', marker: 0.95, order: 0),
            entry('accepted', 'Gas analyzr', marker: 0.85, order: 1),
          ]),
          fallback: result([
            entry('fallback', 'Salewa first aid kit', marker: 0.99),
          ]),
        ),
      );
      expect(o.evidence, 'accepted');
      expect(o.match.bestId, 'a1');
    });

    test('of two accepted targeted entries the higher similarity wins', () {
      // The near match has the higher marker score and is visited first.
      final o = won(
        rank(
          result([
            entry('near', 'Gas analyzr', marker: 0.95, order: 0),
            entry('exact', 'Gas analyzer', marker: 0.85, order: 1),
          ]),
        ),
      );
      expect(o.evidence, 'exact');
    });

    test('ranking prefers accepted over higher marker score', () {
      final o = won(
        rank(
          result(const [], best: null),
          fallback: result([
            entry('unaccepted', 'qqqqqqqq', marker: 0.95, order: 0),
            entry('accepted', 'Gas analyzer', marker: 0.85, order: 1),
          ]),
        ),
      );
      expect(o.evidence, 'accepted');
    });

    test('falls back to accepted fallback entry when targeted is rejected', () {
      final o = won(
        rank(
          result([entry('targeted', 'qqqqqqqq', marker: 0.9)]),
          fallback: result([
            entry('unaccepted', 'qqqqqqqq', marker: 0.86, order: 0),
            entry('accepted', 'Salewa first aid kit', marker: 0.85, order: 1),
          ]),
        ),
      );
      expect(o.evidence, 'accepted');
      expect(o.match.bestId, 'k1');
    });

    test(
      'nothing accepted is a rejection with top evidence and no accepted id',
      () {
        final o = lost(
          rank(
            result([entry('t', 'Gas an', marker: 0.9)]),
            fallback: result([entry('f', 'qqqqqqqq', marker: 0.95)]),
          ),
        );
        // Both unaccepted: the higher similarity ('Gas an') ranks first.
        expect(o.evidence, 't');
        expect(o.reason, OutcomeRejectReason.belowSimilarity);
        expect(o.match, isA<TitleRejected>());
        expect(o.match!.bestScore, greaterThan(0));
      },
    );

    test('no evidence anywhere rejects noMarker with both best scores', () {
      final o = lost(
        rank(
          result(const [], best: 0.4),
          fallback: result(const [], best: 0.6),
        ),
      );
      expect(o.reason, OutcomeRejectReason.noMarker);
      expect(o.evidence, isNull);
      expect(o.match, isNull);
      expect(o.targetedBestMarkerScore, 0.4);
      expect(o.fallbackBestMarkerScore, 0.6);
    });

    test('no evidence without a fallback leaves its best score null', () {
      final o = lost(rank(result(const [], best: 0.4)));
      expect(o.reason, OutcomeRejectReason.noMarker);
      expect(o.targetedBestMarkerScore, 0.4);
      expect(o.fallbackBestMarkerScore, isNull);
    });

    test('index from another mode rejects catalogModeMismatch', () {
      final o = lost(
        rank(
          result([entry('t', 'Gas analyzer')], best: 0.9),
          fallback: result([entry('f', 'Gas analyzer')], best: 0.8),
          mode: GameMode.pve,
        ),
      );
      expect(o.reason, OutcomeRejectReason.catalogModeMismatch);
      expect(o.targetedBestMarkerScore, 0.9);
      expect(o.fallbackBestMarkerScore, 0.8);
    });

    test('an empty title region is matched as an empty title', () {
      final o = lost(
        rank(result([entry('t', 'Gas analyzer', emptyRegion: true)])),
      );
      expect(o.reason, OutcomeRejectReason.titleTooShort);
      expect(o.evidence, 't');
    });

    test('rejection copies best scores from both results', () {
      final o = lost(
        rank(
          result([entry('t', 'qqqqqqqq')], best: 0.91),
          fallback: result(const [], best: 0.7),
        ),
      );
      expect(o.targetedBestMarkerScore, 0.91);
      expect(o.fallbackBestMarkerScore, 0.7);
    });

    test('higher similarity ranks before marker score', () {
      final o = won(
        rank(
          result(const []),
          fallback: result([
            entry('near', 'Gas analyzr', marker: 0.99, order: 0),
            entry('exact', 'Salewa first aid kit', marker: 0.83, order: 1),
          ]),
        ),
      );
      expect(o.evidence, 'exact');
    });

    test('similarity tie is broken by marker score', () {
      final o = won(
        rank(
          result(const []),
          fallback: result([
            entry('low', 'Gas analyzer', marker: 0.85, order: 0),
            entry('high', 'Gas analyzer', marker: 0.95, order: 1),
          ]),
        ),
      );
      expect(o.evidence, 'high');
    });

    test('marker tie is broken by lower peak order', () {
      final o = won(
        rank(
          result(const []),
          fallback: result([
            entry('second', 'Gas analyzer', order: 1),
            entry('first', 'Gas analyzer', order: 0),
          ]),
        ),
      );
      expect(o.evidence, 'first');
    });

    test('a full tie keeps the targeted entry first', () {
      final o = lost(
        rank(
          result([entry('targeted', 'qqqqqqqq')]),
          fallback: result([entry('fallback', 'qqqqqqqq')]),
        ),
      );
      expect(o.evidence, 'targeted');
    });

    test('outcome rejection reasons cover every title rejection reason', () {
      for (final reason in TitleRejectReason.values) {
        expect(OutcomeRejectReason.fromTitle(reason).name, reason.name);
      }
    });
  });

  group('screenshot title recovery', () {
    CatalogItem slugItem(
      String id,
      String name, {
      String? shortName,
      String? normalized,
      bool? noFlea,
    }) => CatalogItem(
      id: id,
      name: name,
      shortName: shortName,
      normalizedName:
          normalized ??
          name
              .toLowerCase()
              .replaceAll('5.45', '545')
              .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
              .replaceAll(RegExp(r'^-+|-+$'), ''),
      noFlea: noFlea,
    );

    ({Uint8List bytes, int width, int height}) drawCrop({
      required List<void Function(List<List<bool>> grid, int x0, int y0)>
      wordPainters,
      int wordGap = 9,
      int height = 22,
      int topMargin = 3,
      int sideMargin = 2,
    }) {
      // Paint each word into a temporary width of 60 columns, then pack.
      final wordGrids = <({List<List<bool>> grid, int width})>[];
      for (final paint in wordPainters) {
        final buf = List.generate(height, (_) => List.filled(64, false));
        paint(buf, 0, topMargin);
        var maxX = -1;
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < 64; x++) {
            if (buf[y][x] && x > maxX) maxX = x;
          }
        }
        wordGrids.add((grid: buf, width: maxX + 1));
      }
      final totalW =
          sideMargin * 2 +
          wordGrids.fold<int>(0, (s, w) => s + w.width) +
          (wordGrids.length - 1) * wordGap;
      final pixels = Uint8List(totalW * height)
        ..fillRange(0, totalW * height, 255);
      var cursorX = sideMargin;
      for (final wg in wordGrids) {
        for (var y = 0; y < height; y++) {
          for (var x = 0; x < wg.width; x++) {
            if (wg.grid[y][x]) {
              pixels[y * totalW + (cursorX + x)] = 0;
            }
          }
        }
        cursorX += wg.width + wordGap;
      }
      return (bytes: pixels, width: totalW, height: height);
    }

    void paintBlock(List<List<bool>> g, int x0, int y0, int w, int h) {
      for (var y = y0; y < y0 + h; y++) {
        for (var x = x0; x < x0 + w; x++) {
          g[y][x] = true;
        }
      }
    }

    void paintPrintedOne(
      List<List<bool>> g,
      int x0,
      int y0, {
      int width = 7,
      int height = 16,
      bool foot = true,
    }) {
      // Two-column solid middle stem from top to bottom.
      final stemX = x0 + (width - 2) ~/ 2;
      for (var y = y0; y < y0 + height; y++) {
        g[y][stemX] = true;
        g[y][stemX + 1] = true;
      }
      // Top serif on the left of the stem (2 columns wide when footless so
      // glyph width stays >= 4 and reaches the foot check).
      g[y0 + 1][stemX - 1] = true;
      g[y0 + 2][stemX - 1] = true;
      if (!foot) {
        g[y0 + 1][stemX - 2] = true;
        g[y0 + 2][stemX - 2] = true;
      }
      // Full foot on the bottom row spanning both sides of the stem.
      if (foot) {
        for (var x = x0; x < x0 + width; x++) {
          g[y0 + height - 1][x] = true;
          g[y0 + height - 2][x] = true;
        }
      }
    }

    void paintWideRoundGlyph(List<List<bool>> g, int x0, int y0) {
      // 12x16 hollow oval: fails height >= 2*width and solid columns.
      for (var y = y0; y < y0 + 16; y++) {
        for (var x = x0; x < x0 + 12; x++) {
          final edgeY = y == y0 || y == y0 + 15;
          final edgeX = x == x0 || x == x0 + 11;
          if (edgeY || edgeX) g[y][x] = true;
        }
      }
    }

    void paintDigitTwo(List<List<bool>> g, int x0, int y0) {
      // 10x16 '2': top bar, right upper, middle bar, left lower, bottom bar.
      for (var x = x0; x < x0 + 10; x++) {
        g[y0][x] = true;
        g[y0 + 7][x] = true;
        g[y0 + 15][x] = true;
      }
      for (var y = y0; y < y0 + 8; y++) {
        g[y][x0 + 8] = true;
        g[y][x0 + 9] = true;
      }
      for (var y = y0 + 7; y < y0 + 16; y++) {
        g[y][x0] = true;
        g[y][x0 + 1] = true;
      }
    }

    ({Uint8List bytes, int width, int height}) buildCodeCrop({
      required int wordCount,
      required int codeWordIndex,
      int letterWidth = 10,
      int letterGap = 2,
      bool foot = true,
      bool wideRoundLast = false,
      bool appendTwo = false,
      int wordGap = 9,
    }) {
      return drawCrop(
        wordGap: wordGap,
        wordPainters: [
          for (var w = 0; w < wordCount; w++)
            (g, x0, y0) {
              if (w != codeWordIndex) {
                paintBlock(g, x0, y0, 14, 16);
              } else {
                paintBlock(g, x0, y0, letterWidth, 16);
                final gx = x0 + letterWidth + letterGap;
                if (wideRoundLast) {
                  paintWideRoundGlyph(g, gx, y0);
                } else {
                  paintPrintedOne(g, gx, y0, foot: foot);
                  if (appendTwo) {
                    paintDigitTwo(g, gx + 7 + 2, y0);
                  }
                }
              }
            },
        ],
      );
    }

    TitleMatch matchShot(
      TitleMatchIndex idx,
      String text, {
      ({Uint8List bytes, int width, int height})? crop,
      bool downscaled = false,
    }) => matchScreenshotTitle(
      idx,
      text,
      GameMode.pvp,
      crop: crop?.bytes,
      cropWidth: crop?.width ?? 0,
      cropHeight: crop?.height ?? 0,
      cropDownscaled: downscaled,
    );

    test('printed one resolves only the exact code', () {
      // V1: ZX1 vs ZX12 and ZX9.
      final v1Index = TitleMatchIndex.build(
        snapshot([
          slugItem('zx1', 'ZX1 Example combat stimulant injector'),
          slugItem('zx12', 'ZX12 Example combat stimulant injector'),
          slugItem('zx9', 'ZX9 Example combat stimulant injector'),
        ], revision: 'rev-v1'),
      );
      const v1Text = 'ZX1 Example combat stimulant injector';
      final v1Crop = buildCodeCrop(wordCount: 5, codeWordIndex: 0);

      final v1Ordinary = rejected(matchTitle(v1Index, v1Text, GameMode.pvp));
      expect(v1Ordinary.reason, TitleRejectReason.ambiguous);
      expect((v1Ordinary.bestId, v1Ordinary.runnerUpId), ('zx1', 'zx12'));

      final v1Rec = accepted(matchShot(v1Index, v1Text, crop: v1Crop));
      expect(v1Rec.bestId, 'zx1');
      expect(v1Rec.runnerUpId, v1Ordinary.runnerUpId);
      expect(v1Rec.bestScore, v1Ordinary.bestScore);
      expect(v1Rec.runnerUpScore, v1Ordinary.runnerUpScore);
      expect(v1Rec.margin, v1Ordinary.margin);
      expect(v1Rec.confirmedBy?.id, v1Ordinary.confirmedBy?.id);
      expect(v1Rec.confirmedBy?.confidence, v1Ordinary.confirmedBy?.confidence);
      expect(v1Rec.revision, 'rev-v1');

      // Middle-code case: Arc Tactical M1 plate carrier (Sea Green) vs M2.
      final m1Index = TitleMatchIndex.build(
        snapshot([
          slugItem('m1', 'Arc Tactical M1 plate carrier (Sea Green)'),
          slugItem('m2', 'Arc Tactical M2 plate carrier (Sea Green)'),
        ], revision: 'rev-m1'),
      );
      const m1Text = 'Arc Tactical M1 plate carrier (Sea Green)';
      final m1Crop = buildCodeCrop(wordCount: 7, codeWordIndex: 2);

      final m1Ordinary = rejected(matchTitle(m1Index, m1Text, GameMode.pvp));
      expect(m1Ordinary.reason, TitleRejectReason.ambiguous);
      expect((m1Ordinary.bestId, m1Ordinary.runnerUpId), ('m1', 'm2'));

      final m1Rec = accepted(matchShot(m1Index, m1Text, crop: m1Crop));
      expect(m1Rec.bestId, 'm1');
      expect(m1Rec.runnerUpId, m1Ordinary.runnerUpId);
      expect(m1Rec.bestScore, m1Ordinary.bestScore);
      expect(m1Rec.runnerUpScore, m1Ordinary.runnerUpScore);
      expect(m1Rec.margin, m1Ordinary.margin);
      expect(m1Rec.revision, 'rev-m1');
    });

    test('text cannot replace missing digit evidence', () {
      final v1Items = [
        slugItem('zx1', 'ZX1 Example combat stimulant injector'),
        slugItem('zx12', 'ZX12 Example combat stimulant injector'),
        slugItem('zx9', 'ZX9 Example combat stimulant injector'),
      ];
      final v1Index = TitleMatchIndex.build(
        snapshot(v1Items, revision: 'rev-v1'),
      );
      const v1Text = 'ZX1 Example combat stimulant injector';
      final ordinary = rejected(matchTitle(v1Index, v1Text, GameMode.pvp));

      void expectSameRefusal(TitleMatch actual, TitleRejected expected) {
        final r = rejected(actual);
        expect(r.reason, expected.reason);
        expect(r.bestId, expected.bestId);
        expect(r.runnerUpId, expected.runnerUpId);
        expect(r.candidates, expected.candidates);
      }

      final validCrop = buildCodeCrop(wordCount: 5, codeWordIndex: 0);
      // Wide round glyph, appended 2, no gap, bare stem without foot (width 4),
      // word gap below 8, missing crop, downscaled crop.
      for (final badCrop in [
        buildCodeCrop(wordCount: 5, codeWordIndex: 0, wideRoundLast: true),
        buildCodeCrop(wordCount: 5, codeWordIndex: 0, appendTwo: true),
        buildCodeCrop(wordCount: 5, codeWordIndex: 0, letterGap: 0),
        buildCodeCrop(wordCount: 5, codeWordIndex: 0, foot: false),
        buildCodeCrop(wordCount: 5, codeWordIndex: 0, wordGap: 7),
      ]) {
        expectSameRefusal(matchShot(v1Index, v1Text, crop: badCrop), ordinary);
      }

      // Repeated-11 competitor (ZX11) must refuse even with a valid printed 1.
      final zx11Index = TitleMatchIndex.build(
        snapshot([
          ...v1Items,
          slugItem('zx11', 'ZX11 Example combat stimulant injector'),
        ]),
      );
      expectSameRefusal(
        matchShot(zx11Index, v1Text, crop: validCrop),
        rejected(matchTitle(zx11Index, v1Text, GameMode.pvp)),
      );

      // Last-word code flush with right edge (< 8 trailing white columns).
      final endIndex = TitleMatchIndex.build(
        snapshot([
          slugItem('e1', 'Arc Tactical plate carrier (Sea Green) M1'),
          slugItem('e2', 'Arc Tactical plate carrier (Sea Green) M12'),
        ]),
      );
      const endText = 'Arc Tactical plate carrier (Sea Green) M1';
      final flushEndCrop = buildCodeCrop(wordCount: 7, codeWordIndex: 6);
      expectSameRefusal(
        matchShot(endIndex, endText, crop: flushEndCrop),
        rejected(matchTitle(endIndex, endText, GameMode.pvp)),
      );
      expectSameRefusal(matchShot(v1Index, v1Text), ordinary);
      expectSameRefusal(
        matchShot(v1Index, v1Text, crop: validCrop, downscaled: true),
        ordinary,
      );

      // Another close title differing outside the model token.
      final extraIndex = TitleMatchIndex.build(
        snapshot([
          ...v1Items,
          slugItem('zx1-alt', 'ZX1 Example combat stimulant injecter'),
        ]),
      );
      expectSameRefusal(
        matchShot(extraIndex, v1Text, crop: validCrop),
        rejected(matchTitle(extraIndex, v1Text, GameMode.pvp)),
      );

      // Raw punctuation change that preserves slug score.
      const punctText = 'ZX1 Example, combat stimulant injector';
      expectSameRefusal(
        matchShot(v1Index, punctText, crop: validCrop),
        rejected(matchTitle(v1Index, punctText, GameMode.pvp)),
      );
    });

    test('shared names never identify a variant', () {
      final validCrop = buildCodeCrop(wordCount: 5, codeWordIndex: 0);

      void expectSharedAmbiguous(
        List<CatalogItem> items,
        String text,
        List<String> sharedIds,
      ) {
        final idx = TitleMatchIndex.build(snapshot(items));
        final r = rejected(matchShot(idx, text, crop: validCrop));
        expect(r.reason, TitleRejectReason.ambiguous);
        expect(r.candidates.map((c) => c.id), containsAll(sharedIds));
      }

      // Mixed flea status and equal flea status pairs with different slugs.
      expectSharedAmbiguous(
        [
          slugItem(
            'case-a',
            'Sample gear case',
            normalized: 'sample-gear-case',
            noFlea: false,
          ),
          slugItem(
            'case-b',
            'Sample gear case',
            normalized: 'sample-gear-case-marked',
            noFlea: true,
          ),
        ],
        'Sample gear case',
        ['case-a', 'case-b'],
      );
      expectSharedAmbiguous(
        [
          slugItem(
            'med-a',
            'Sample supply case',
            normalized: 'sample-supply-case',
            noFlea: true,
          ),
          slugItem(
            'med-b',
            'Sample supply case',
            normalized: 'sample-supply-case-marked',
            noFlea: true,
          ),
        ],
        'Sample supply case',
        ['med-a', 'med-b'],
      );

      // Duplicate V1 winner and duplicate V2 base.
      expectSharedAmbiguous(
        [
          slugItem(
            'zx1-a',
            'ZX1 Example combat stimulant injector',
            normalized: 'zx1-example-combat-stimulant-injector',
          ),
          slugItem(
            'zx1-b',
            'ZX1 Example combat stimulant injector',
            normalized: 'zx1-example-combat-stimulant-injector-2',
          ),
          slugItem('zx12', 'ZX12 Example combat stimulant injector'),
        ],
        'ZX1 Example combat stimulant injector',
        ['zx1-a', 'zx1-b'],
      );
      expectSharedAmbiguous(
        [
          slugItem(
            'base-a',
            'Arc XR-515 5.45x39 carbine',
            shortName: 'XR-515',
            normalized: 'arc-xr-515-545x39-carbine',
          ),
          slugItem(
            'base-b',
            'Arc XR-515 5.45x39 carbine',
            shortName: 'XR-515',
            normalized: 'arc-xr-515-545x39-carbine-2',
          ),
          slugItem(
            'def',
            'Arc XR-515 5.45x39 carbine Default',
            normalized: 'arc-xr-515-545x39-carbine-default',
          ),
        ],
        'Arc XR-S15 5.45x39 carbine XR-515 Pine',
        ['base-a', 'base-b'],
      );
    });

    test('repeated model leaves a clear base', () {
      final intactCrop = buildCodeCrop(wordCount: 6, codeWordIndex: 1);
      for (final (baseId, defaultId) in [
        ('a-base', 'b-default'),
        ('z-base', 'a-default'),
      ]) {
        final index = TitleMatchIndex.build(
          snapshot([
            slugItem(baseId, 'Arc XR-515 5.45x39 carbine', shortName: 'XR-515'),
            slugItem(defaultId, 'Arc XR-515 5.45x39 carbine Default'),
          ], revision: 'rev-v2'),
        );

        for (final (fullText, prefixText) in [
          (
            'Arc XR-S15 5.45x39 carbine XR-515 Pine',
            'Arc XR-S15 5.45x39 carbine',
          ),
          (
            'Arc XR-515 5.45x39 carbine XR-515 Pine',
            'Arc XR-515 5.45x39 carbine',
          ),
        ]) {
          final ordinary = rejected(matchTitle(index, fullText, GameMode.pvp));
          expect(ordinary.reason, TitleRejectReason.ambiguous);
          expect(ordinary.margin, 0.0);

          final expectedPrefix = accepted(
            matchTitle(index, prefixText, GameMode.pvp),
          );
          final rec = accepted(matchShot(index, fullText, crop: intactCrop));
          expect(rec.bestId, baseId);
          expect(rec.bestScore, expectedPrefix.bestScore);
          expect(rec.runnerUpId, expectedPrefix.runnerUpId);
          expect(rec.runnerUpScore, expectedPrefix.runnerUpScore);
          expect(rec.margin, expectedPrefix.margin);
          expect(rec.confirmedBy?.id, expectedPrefix.confirmedBy?.id);
          expect(
            rec.confirmedBy?.confidence,
            expectedPrefix.confirmedBy?.confidence,
          );
          expect(rec.revision, 'rev-v2');
        }
      }
    });

    test('keeps variants and refuses unsupported tails', () {
      final intactCrop = buildCodeCrop(wordCount: 6, codeWordIndex: 1);
      final baseItems = [
        slugItem('a-base', 'Arc XR-515 5.45x39 carbine', shortName: 'XR-515'),
        slugItem('b-default', 'Arc XR-515 5.45x39 carbine Default'),
      ];
      final baseIndex = TitleMatchIndex.build(snapshot(baseItems));

      void expectUnchangedRefusal(TitleMatchIndex idx, String text) {
        final ordinary = rejected(matchTitle(idx, text, GameMode.pvp));
        final shot = rejected(matchShot(idx, text, crop: intactCrop));
        expect(shot.reason, ordinary.reason);
        expect(shot.bestId, ordinary.bestId);
        expect(shot.runnerUpId, ordinary.runnerUpId);
        expect(shot.candidates, ordinary.candidates);
      }

      // Mismatched repeated model and second slip.
      expectUnchangedRefusal(
        baseIndex,
        'Arc XR-S15 5.45x39 carbine XR-516 Pine',
      );
      expectUnchangedRefusal(
        baseIndex,
        'Arc XR-S1S 5.45x39 carbine XR-515 Pine',
      );

      // Missing short-name metadata.
      expectUnchangedRefusal(
        TitleMatchIndex.build(
          snapshot([
            slugItem('a-base', 'Arc XR-515 5.45x39 carbine'),
            slugItem('b-default', 'Arc XR-515 5.45x39 carbine Default'),
          ]),
        ),
        'Arc XR-S15 5.45x39 carbine XR-515 Pine',
      );

      // Competing raw base variant scoring strictly below the base/Default tie.
      final variantIndex = TitleMatchIndex.build(
        snapshot([
          ...baseItems,
          slugItem(
            'c-variant',
            'Arc XR-515 5.45x39 carbine Tactical Long Barrel Edition',
          ),
        ]),
      );
      final variantOrdinary = rejected(
        matchTitle(
          variantIndex,
          'Arc XR-S15 5.45x39 carbine XR-515 Pine',
          GameMode.pvp,
        ),
      );
      expect(
        variantOrdinary.candidates[0].score,
        variantOrdinary.candidates[1].score,
      );
      expect(
        variantOrdinary.candidates[2].score,
        lessThan(variantOrdinary.candidates[0].score),
      );
      expectUnchangedRefusal(
        variantIndex,
        'Arc XR-S15 5.45x39 carbine XR-515 Pine',
      );
      expectUnchangedRefusal(
        TitleMatchIndex.build(
          snapshot([
            ...baseItems,
            slugItem(
              'c-third',
              'Arc XR-515 5.45x39 carbine-Z',
              normalized: 'arc-xr-515-545x39-carbine-zzzzzzz',
            ),
          ]),
        ),
        'Arc XR-S15 5.45x39 carbine XR-515 Pine',
      );

      // Close competing base leaves the base margin below .05.
      final closeBaseIndex = TitleMatchIndex.build(
        snapshot([
          ...baseItems,
          slugItem('c-close', 'Arc XR-516 5.45x39 carbine'),
        ]),
      );
      expectUnchangedRefusal(
        closeBaseIndex,
        'Arc XR-S15 5.45x39 carbine XR-515 Pine',
      );

      // Exact Default and exact longer variant keep ordinary accepted IDs.
      expect(
        accepted(
          matchShot(
            baseIndex,
            'Arc XR-515 5.45x39 carbine Default',
            crop: intactCrop,
          ),
        ).bestId,
        'b-default',
      );
      expect(
        accepted(
          matchShot(
            variantIndex,
            'Arc XR-515 5.45x39 carbine Tactical Long Barrel Edition',
            crop: intactCrop,
          ),
        ).bestId,
        'c-variant',
      );

      // Two fallback entries disable screenshot recovery in rankOutcome.
      final v1Idx = TitleMatchIndex.build(
        snapshot([
          slugItem('zx1', 'ZX1 Example combat stimulant injector'),
          slugItem('zx12', 'ZX12 Example combat stimulant injector'),
        ]),
      );
      final v1Crop = buildCodeCrop(wordCount: 5, codeWordIndex: 0);
      final twoFallback = rankOutcome<String>(
        v1Idx,
        targeted: const RecognitionResultInput(
          entries: [],
          bestMarkerScore: null,
        ),
        fallback: RecognitionResultInput(
          bestMarkerScore: 0.95,
          entries: [
            RankableEvidence(
              evidence: 'first',
              markerScore: 0.95,
              text: 'ZX1 Example combat stimulant injector',
              emptyTitleRegion: false,
              peakOrder: 0,
              crop: v1Crop.bytes,
              cropWidth: v1Crop.width,
              cropHeight: v1Crop.height,
            ),
            const RankableEvidence(
              evidence: 'second',
              markerScore: 0.90,
              text: 'qqqqqqqq',
              emptyTitleRegion: false,
              peakOrder: 1,
            ),
          ],
        ),
        mode: GameMode.pvp,
        screenshotRecovery: true,
      );
      expect(
        twoFallback,
        isA<OutcomeRejected<String>>().having(
          (o) => o.reason,
          'reason',
          OutcomeRejectReason.ambiguous,
        ),
      );
    });
  });
}
