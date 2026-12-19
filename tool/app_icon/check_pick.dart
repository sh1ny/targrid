// Checks that the committed app icon source is the candidate its record
// picked. Tests do not read the design record under docs/, so this runs as a
// tool step of `mise run test`, after the suites.
import 'dart:io';

import 'provenance.dart';

/// Folder of the committed icon sources and their source record.
const String committedIconDir = 'windows/runner/resources/app_icon';

/// Folder of the candidates record the source record picks from.
const String committedCandidatesDir = 'docs/design/app-icon/candidates';

/// Checks the source record in [iconDir] against the candidates record in
/// [candidatesDir].
///
/// Both records must parse, `pickedCandidate` and a non-null `concept` must be
/// recorded candidates, the record's `concept` must be the picked candidate's,
/// and `app_icon.svg` must be byte for byte the picked candidate. Returns one
/// failure per problem, each naming the file at fault; empty when all hold.
List<String> checkCommittedPick({
  String iconDir = committedIconDir,
  String candidatesDir = committedCandidatesDir,
}) {
  final recordPath = '$iconDir/provenance.json';
  final candidatesPath = '$candidatesDir/provenance.json';
  final svgPath = '$iconDir/$sourceSvgName';
  for (final path in [recordPath, candidatesPath, svgPath]) {
    if (!File(path).existsSync()) return ['$path: missing'];
  }

  final SourceRecord record;
  switch (parseSourceRecord(File(recordPath).readAsStringSync())) {
    case SourceInvalid(:final failures):
      return [for (final f in failures) '$recordPath: $f'];
    case SourceParsed(record: final parsed):
      record = parsed;
  }
  final CandidatesParsed candidates;
  switch (parseCandidatesRecord(
    File(candidatesPath).readAsStringSync(),
    fileExists: (file) => File('$candidatesDir/$file').existsSync(),
  )) {
    case CandidatesInvalid(:final failures):
      return [for (final f in failures) '$candidatesPath: $f'];
    case final CandidatesParsed parsed:
      candidates = parsed;
  }

  final mismatches = checkSourceAgainstCandidates(record, candidates);
  if (mismatches.isNotEmpty) {
    return [for (final m in mismatches) '$recordPath: $m'];
  }
  final picked = candidates.candidates.singleWhere(
    (c) => c.file == record.pickedCandidate,
  );
  final svg = File(svgPath).readAsBytesSync();
  final pickedBytes = File('$candidatesDir/${record.pickedCandidate}')
      .readAsBytesSync();
  return [
    if (record.concept != picked.concept)
      '$recordPath: concept "${record.concept}" is not the concept of '
          '${record.pickedCandidate} ("${picked.concept}")',
    if (!_sameBytes(svg, pickedBytes))
      '$svgPath: differs from the picked candidate '
          '$candidatesDir/${record.pickedCandidate}',
  ];
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Runs [checkCommittedPick] from the project root; exits 1 on a failure.
void main() {
  final failures = checkCommittedPick();
  if (failures.isEmpty) {
    stdout.writeln('App icon: app_icon.svg is the picked candidate.');
    return;
  }
  failures.forEach(stderr.writeln);
  exitCode = 1;
}
