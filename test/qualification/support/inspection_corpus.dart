/// Pure parts of the inspection corpus runner: corpus and baseline parsing,
/// output-path checks, and strict full-screenshot and provisional comparisons.
///
/// Nothing here loads the vision runtime, so the pure helpers run offline in
/// unit tests; the qualification test supplies the real service.
library;

import 'dart:convert';
import 'dart:io';

import 'package:targrid/application/output_path_guard.dart';
import 'package:targrid/application/scan_input.dart';
import 'package:targrid/application/scan_result.dart';
import 'package:targrid/data/vision/inspection_evidence.dart';
import 'package:targrid/domain/title_matching.dart';

/// The expected outcome that means "no item may be accepted".
const String rejectOutcome = 'reject';

/// The corpus subdirectory the run writes its report and crops into.
const String corpusOutputDir = 'out';

/// The first of [inputs], paths relative to [corpusDir], that is its
/// [corpusOutputDir] or lies inside it, or null when none does.
///
/// Each input is compared canonically through `unsafeOutputReason`: links and
/// junctions are resolved, `.` and `..` segments collapse, and case is ignored
/// on Windows. An input that is itself a link or sits below one is named too,
/// since its real location cannot be trusted to stay outside the output. The
/// run refuses to write anything when this is not null, so it never
/// overwrites an input.
String? inputInsideOutput(String corpusDir, Iterable<String> inputs) {
  final sep = Platform.pathSeparator;
  final output = '$corpusDir$sep$corpusOutputDir';
  for (final input in inputs) {
    final reason = unsafeOutputReason(
      '$corpusDir$sep$input',
      protectedDirectories: [output],
    );
    if (reason != null) return input;
  }
  return null;
}

/// One corpus entry.
final class CorpusCase {
  /// Creates a case.
  const CorpusCase({
    required this.id,
    required this.image,
    required this.clientWidth,
    required this.clientHeight,
    required this.kind,
    required this.expected,
    this.cursorX,
    this.cursorY,
  });

  /// Unique case name.
  final String id;

  /// Image path, relative to the corpus directory.
  final String image;

  /// Game client width in pixels; the image is the whole client.
  final int clientWidth;

  /// Game client height in pixels.
  final int clientHeight;

  /// Whether the case is read through the targeted region or the whole client.
  final InspectionFrameKind kind;

  /// Cursor x in client pixels; set for targeted cases.
  final int? cursorX;

  /// Cursor y in client pixels; set for targeted cases.
  final int? cursorY;

  /// The expected item ID, or [rejectOutcome].
  final String expected;
}

Never _bad(String message) => throw FormatException(message);

T _field<T>(Map<String, Object?> map, String key, String where) {
  final value = map[key];
  if (value is T) return value;
  _bad('$where: "$key" must be a $T');
}

/// Parses `corpus.json`: an object with a `cases` list. Each case has `id`,
/// `image`, `client` (`width`, `height`), `kind` (`targeted` or `fullClient`),
/// `expected` (an item ID or `reject`) and, for targeted cases, `cursor`
/// (`x`, `y`, in client pixels).
///
/// Throws [FormatException] on any malformed or inconsistent entry.
List<CorpusCase> parseCorpus(String source) {
  final root = jsonDecode(source);
  if (root is! Map<String, Object?>) _bad('corpus must be a JSON object');
  final list = root['cases'];
  if (list is! List) _bad('corpus needs a "cases" list');
  final seen = <String>{};
  return [
    for (final (index, raw) in list.indexed) _parseCase(index, raw, seen),
  ];
}

/// Ids that are portable file basenames: letters, digits, `.`, `_` and `-`,
/// starting with a letter or digit and not ending with `.`.
final _cropSafeId = RegExp(r'^[A-Za-z0-9](?:[A-Za-z0-9._-]*[A-Za-z0-9_-])?$');

/// Windows device names, which are reserved with or without an extension.
final _reservedName = RegExp(
  r'^(?:con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\..*)?$',
  caseSensitive: false,
);

CorpusCase _parseCase(int index, Object? raw, Set<String> seen) {
  final where = 'case #$index';
  if (raw is! Map<String, Object?>) _bad('$where must be an object');
  final id = _field<String>(raw, 'id', where);
  // Ids name crop files, which collide without case on Windows.
  if (!_cropSafeId.hasMatch(id) || _reservedName.hasMatch(id)) {
    _bad('$where: id "$id" cannot name a Windows crop file');
  }
  if (!seen.add(id.toLowerCase())) {
    _bad('$where: id "$id" is not unique (compared without case)');
  }
  final client = _field<Map<String, Object?>>(raw, 'client', id);
  final width = _field<int>(client, 'width', id);
  final height = _field<int>(client, 'height', id);
  if (width <= 0 || height <= 0) _bad('$id: client size must be > 0');
  final kind = switch (_field<String>(raw, 'kind', id)) {
    'targeted' => InspectionFrameKind.targeted,
    'fullClient' => InspectionFrameKind.fullClient,
    final other => _bad('$id: unknown kind "$other"'),
  };
  final expected = _field<String>(raw, 'expected', id);
  if (expected.isEmpty) _bad('$id: expected must not be empty');
  int? cx;
  int? cy;
  if (kind == InspectionFrameKind.targeted) {
    final cursor = _field<Map<String, Object?>>(raw, 'cursor', id);
    cx = _field<int>(cursor, 'x', id);
    cy = _field<int>(cursor, 'y', id);
    if (cx < 0 || cy < 0 || cx >= width || cy >= height) {
      _bad('$id: cursor ($cx, $cy) is outside the client');
    }
  }
  return CorpusCase(
    id: id,
    image: _field<String>(raw, 'image', id),
    clientWidth: width,
    clientHeight: height,
    kind: kind,
    expected: expected,
    cursorX: cx,
    cursorY: cy,
  );
}

/// Reference per-case outcomes: item ID or [rejectOutcome].
final class Baseline {
  /// Creates a baseline.
  const Baseline(this.outcomes);

  /// Outcome by case ID.
  final Map<String, String> outcomes;
}

/// Parses `baseline.json`: `{"cases": {"<case id>": "<item id>|reject"}}`.
Baseline parseBaseline(String source) {
  final root = jsonDecode(source);
  if (root is! Map<String, Object?>) _bad('baseline must be a JSON object');
  final cases = root['cases'];
  if (cases is! Map) _bad('baseline needs a "cases" object');
  final outcomes = <String, String>{};
  for (final MapEntry(:key, :value) in cases.entries) {
    if (key is! String || value is! String) {
      _bad('baseline entry "$key" must map a string to a string');
    }
    outcomes[key] = value;
  }
  return Baseline(outcomes);
}

/// Coverage and false-positive counts over a set of outcomes.
final class Tally {
  /// Creates a tally.
  const Tally({
    required this.expectedItemCases,
    required this.correct,
    required this.falsePositives,
  });

  /// Cases that expect an item.
  final int expectedItemCases;

  /// Cases whose expected item was accepted.
  final int correct;

  /// Cases that accepted something they should not have.
  final int falsePositives;

  /// Correct over expected; 1 when no case expects an item.
  double get coverage =>
      expectedItemCases == 0 ? 1 : correct / expectedItemCases;

  /// The JSON form.
  Map<String, Object?> toJson() => {
    'expectedItemCases': expectedItemCases,
    'correct': correct,
    'coverage': coverage,
    'falsePositives': falsePositives,
  };
}

/// Counts [outcomes] (case ID to outcome) against [expected] (case ID to
/// expected), over the case IDs in both.
Tally tallyOutcomes(
  Map<String, String> expected,
  Map<String, String> outcomes,
) {
  var items = 0;
  var correct = 0;
  var falsePositives = 0;
  for (final MapEntry(:key, :value) in outcomes.entries) {
    final want = expected[key];
    if (want == null) continue;
    if (want != rejectOutcome) {
      items++;
      if (value == want) correct++;
    }
    if (value != rejectOutcome && value != want) falsePositives++;
  }
  return Tally(
    expectedItemCases: items,
    correct: correct,
    falsePositives: falsePositives,
  );
}

/// Outcome marker for a case whose decode or vision job failed.
const String failedOutcome = 'failed';

/// Per-case outcome of a full-screenshot qualification run.
final class ScreenshotCaseReport {
  /// Creates a full-screenshot case report.
  const ScreenshotCaseReport({
    required this.caseId,
    required this.expected,
    required this.outcome,
    required this.failed,
    required this.clientWidth,
    required this.clientHeight,
    required this.imageWidth,
    required this.imageHeight,
    this.rejection,
  });

  /// Case identifier.
  final String caseId;

  /// Expected item ID, or [rejectOutcome].
  final String expected;

  /// Produced item ID, [rejectOutcome], or [failedOutcome].
  final String outcome;

  /// Whether decode or vision failed; a failed job never counts as a valid
  /// rejection.
  final bool failed;

  /// Declared client width.
  final int clientWidth;

  /// Declared client height.
  final int clientHeight;

  /// Actual decoded image width.
  final int imageWidth;

  /// Actual decoded image height.
  final int imageHeight;

  /// Optional refusal reason for diagnostics.
  final String? rejection;

  /// Whether this case matched its expected item without failing.
  bool get correct =>
      !failed && expected != rejectOutcome && outcome == expected;

  /// Whether this case accepted an item it should not have.
  bool get falsePositive =>
      !failed && outcome != rejectOutcome && outcome != expected;

  /// Whether decoded dimensions differ from the declared client dimensions.
  bool get dimensionMismatch =>
      imageWidth != clientWidth || imageHeight != clientHeight;
}

/// Strict per-case comparison of full-screenshot outcomes against a frozen
/// [Baseline].
///
/// Unlike aggregate tallies, any lost correct case, new false positive,
/// failed job (including on negative cases), missing baseline case, or
/// dimension mismatch fails the comparison even when totals improve.
final class ScreenshotBaselineComparison {
  /// Creates a strict per-case comparison.
  const ScreenshotBaselineComparison({
    required this.baseline,
    required this.current,
    required this.regressions,
    required this.newFalsePositives,
    required this.failedCases,
    required this.missingBaselineCases,
    required this.unbaselinedCases,
    required this.dimensionMismatches,
    required this.improvements,
  });

  /// The baseline's tally over shared cases.
  final Tally baseline;

  /// This run's tally over shared cases.
  final Tally current;

  /// Cases the baseline got right and this run did not.
  final List<String> regressions;

  /// Cases this run accepted wrongly and the baseline did not.
  final List<String> newFalsePositives;

  /// Cases whose decode or vision job failed.
  final List<String> failedCases;

  /// Baseline case IDs omitted from this run.
  final List<String> missingBaselineCases;

  /// Run case IDs with no corresponding row in the baseline.
  final List<String> unbaselinedCases;

  /// Cases whose decoded image dimensions did not match declared client size.
  final List<String> dimensionMismatches;

  /// Cases this run got right and the baseline did not.
  final List<String> improvements;

  /// Whether every per-case invariant passed.
  bool get passed =>
      regressions.isEmpty &&
      newFalsePositives.isEmpty &&
      failedCases.isEmpty &&
      missingBaselineCases.isEmpty &&
      unbaselinedCases.isEmpty &&
      dimensionMismatches.isEmpty;
}

/// Maps a [ScreenshotScanOutcome] for [corpusCase] into a
/// [ScreenshotCaseReport].
ScreenshotCaseReport screenshotCaseReportFromOutcome(
  CorpusCase corpusCase,
  ScreenshotScanOutcome outcome, {
  required int imageWidth,
  required int imageHeight,
}) => switch (outcome) {
  ScreenshotScanAccepted(:final itemId) => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: itemId,
    failed: false,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
  ),
  ScreenshotScanMatchRejected(:final outcome) => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: outcome.reason == OutcomeRejectReason.matcherFailed
        ? failedOutcome
        : rejectOutcome,
    failed: outcome.reason == OutcomeRejectReason.matcherFailed,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    rejection: outcome.reason.name,
  ),
  ScreenshotScanCatalogUnavailable() => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: failedOutcome,
    failed: true,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    rejection: ScanRejectReason.catalogUnavailable.name,
  ),
  ScreenshotScanJobRejected(:final reason) => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: rejectOutcome,
    failed: false,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    rejection: reason.name,
  ),
  ScreenshotScanDecodeFailed(:final code) => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: failedOutcome,
    failed: true,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    rejection: code.name,
  ),
  ScreenshotScanWorkerFailed(:final failure) => ScreenshotCaseReport(
    caseId: corpusCase.id,
    expected: corpusCase.expected,
    outcome: failedOutcome,
    failed: true,
    clientWidth: corpusCase.clientWidth,
    clientHeight: corpusCase.clientHeight,
    imageWidth: imageWidth,
    imageHeight: imageHeight,
    rejection: failure.code.name,
  ),
};

/// Compares full-screenshot [reports] strictly per case against [baseline].
ScreenshotBaselineComparison compareScreenshotWithBaseline(
  List<ScreenshotCaseReport> reports,
  Baseline baseline,
) {
  final byId = {for (final r in reports) r.caseId: r};
  final missingBaselineCases = <String>[
    for (final id in baseline.outcomes.keys)
      if (!byId.containsKey(id)) id,
  ];
  final unbaselinedCases = <String>[
    for (final r in reports)
      if (!baseline.outcomes.containsKey(r.caseId)) r.caseId,
  ];
  final failedCases = <String>[
    for (final r in reports)
      if (r.failed) r.caseId,
  ];
  final dimensionMismatches = <String>[
    for (final r in reports)
      if (r.dimensionMismatch) r.caseId,
  ];

  final shared = [
    for (final r in reports)
      if (baseline.outcomes.containsKey(r.caseId)) r,
  ];
  final expected = {for (final r in shared) r.caseId: r.expected};
  final regressions = <String>[];
  final newFalsePositives = <String>[];
  final improvements = <String>[];
  for (final r in shared) {
    final reference = baseline.outcomes[r.caseId]!;
    final referenceCorrect =
        r.expected != rejectOutcome && reference == r.expected;
    final referenceWrong =
        reference != rejectOutcome && reference != r.expected;
    if (referenceCorrect && !r.correct) regressions.add(r.caseId);
    if (!referenceCorrect && r.correct) improvements.add(r.caseId);
    if (r.falsePositive && !referenceWrong) newFalsePositives.add(r.caseId);
  }
  return ScreenshotBaselineComparison(
    baseline: tallyOutcomes(expected, baseline.outcomes),
    current: tallyOutcomes(expected, {
      for (final r in shared) r.caseId: r.failed ? rejectOutcome : r.outcome,
    }),
    regressions: regressions,
    newFalsePositives: newFalsePositives,
    failedCases: failedCases,
    missingBaselineCases: missingBaselineCases,
    unbaselinedCases: unbaselinedCases,
    dimensionMismatches: dimensionMismatches,
    improvements: improvements,
  );
}

/// One provisional shape-set expectation (separate from owner-confirmed labels).
final class ProvisionalShapeCase {
  /// Creates a provisional expectation for [id].
  const ProvisionalShapeCase({required this.id, required this.expected});

  /// Neutral case identifier.
  final String id;

  /// Provisional expected item ID or exact refusal reason.
  final String expected;
}

/// One observed full-screenshot outcome for provisional per-case comparison.
final class ProvisionalShapeOutcome {
  /// Creates an observed outcome for [caseId].
  const ProvisionalShapeOutcome({
    required this.caseId,
    required this.outcome,
    required this.failed,
  });

  /// Neutral case identifier.
  final String caseId;

  /// Accepted item ID, exact refusal reason, or [failedOutcome].
  final String outcome;

  /// Whether decode, worker, or title matching failed.
  final bool failed;
}

/// Result of comparing provisional private sample outcomes per case.
final class ProvisionalComparisonResult {
  /// Creates a provisional comparison result.
  const ProvisionalComparisonResult({
    required this.mismatches,
    required this.missingCases,
    required this.duplicateCases,
    required this.unexpectedCases,
    required this.failedCases,
    required this.matchedCount,
  });

  /// Case IDs whose observed item ID or refusal reason differed from expected.
  final List<String> mismatches;

  /// Expected case IDs absent from the observed outcomes.
  final List<String> missingCases;

  /// Case IDs appearing more than once in expected or observed inputs.
  final List<String> duplicateCases;

  /// Observed case IDs not present in the expected set.
  final List<String> unexpectedCases;

  /// Case IDs whose decode, worker, or matcher failed.
  final List<String> failedCases;

  /// Number of cases matching their provisional expectation without failure.
  final int matchedCount;

  /// Whether every case matched its provisional expectation without errors.
  bool get passed =>
      mismatches.isEmpty &&
      missingCases.isEmpty &&
      duplicateCases.isEmpty &&
      unexpectedCases.isEmpty &&
      failedCases.isEmpty;
}

/// Converts a [ScreenshotScanOutcome] for [caseId] into a
/// [ProvisionalShapeOutcome].
ProvisionalShapeOutcome provisionalOutcomeFromScan(
  String caseId,
  ScreenshotScanOutcome outcome,
) => switch (outcome) {
  ScreenshotScanAccepted(:final itemId) => ProvisionalShapeOutcome(
    caseId: caseId,
    outcome: itemId,
    failed: false,
  ),
  ScreenshotScanMatchRejected(:final outcome) => ProvisionalShapeOutcome(
    caseId: caseId,
    outcome: outcome.reason == OutcomeRejectReason.matcherFailed
        ? failedOutcome
        : outcome.reason.name,
    failed: outcome.reason == OutcomeRejectReason.matcherFailed,
  ),
  ScreenshotScanJobRejected(:final reason) => ProvisionalShapeOutcome(
    caseId: caseId,
    outcome: reason.name,
    failed: false,
  ),
  ScreenshotScanCatalogUnavailable() ||
  ScreenshotScanDecodeFailed() ||
  ScreenshotScanWorkerFailed() => ProvisionalShapeOutcome(
    caseId: caseId,
    outcome: failedOutcome,
    failed: true,
  ),
};

/// Compares observed provisional outcomes strictly per case against [expected].
ProvisionalComparisonResult compareProvisionalOutcomes(
  List<ProvisionalShapeCase> expected,
  List<ProvisionalShapeOutcome> actual,
) {
  final duplicateCases = <String>[];
  final expectedById = <String, ProvisionalShapeCase>{};
  for (final e in expected) {
    if (expectedById.containsKey(e.id)) {
      if (!duplicateCases.contains(e.id)) duplicateCases.add(e.id);
    } else {
      expectedById[e.id] = e;
    }
  }
  final actualById = <String, ProvisionalShapeOutcome>{};
  for (final a in actual) {
    if (actualById.containsKey(a.caseId)) {
      if (!duplicateCases.contains(a.caseId)) duplicateCases.add(a.caseId);
    } else {
      actualById[a.caseId] = a;
    }
  }
  final missingCases = <String>[
    for (final id in expectedById.keys)
      if (!actualById.containsKey(id)) id,
  ];
  final unexpectedCases = <String>[
    for (final id in actualById.keys)
      if (!expectedById.containsKey(id)) id,
  ];
  final failedCases = <String>[
    for (final a in actual)
      if (a.failed && !duplicateCases.contains(a.caseId)) a.caseId,
  ];
  final mismatches = <String>[];
  var matchedCount = 0;
  for (final entry in expectedById.entries) {
    final id = entry.key;
    final observed = actualById[id];
    if (observed == null || observed.failed) continue;
    if (observed.outcome == entry.value.expected) {
      matchedCount++;
    } else {
      mismatches.add(id);
    }
  }
  return ProvisionalComparisonResult(
    mismatches: mismatches,
    missingCases: missingCases,
    duplicateCases: duplicateCases,
    unexpectedCases: unexpectedCases,
    failedCases: failedCases,
    matchedCount: matchedCount,
  );
}
