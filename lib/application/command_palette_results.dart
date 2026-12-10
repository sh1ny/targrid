import '../domain/catalog.dart' show GameMode;
import '../domain/number_text.dart';

/// The displayed group order, also used for keyboard traversal.
enum PaletteGroup {
  items('Items'),
  quests('Quests'),
  maps('Maps'),
  commands('Commands');

  const PaletteGroup(this.label);

  /// The player-facing group heading.
  final String label;
}

/// The status to show when a source has no usable data.
enum PaletteSourceStatus { ready, loading, failed }

/// The operation selected by activating a row.
enum PaletteRowRole { match, showAll, recover }

/// A row's identity, independent of order and scoped to the mode if applicable.
typedef PaletteId = ({
  PaletteGroup group,
  GameMode? mode,
  PaletteRowRole role,
  String value,
});

/// A visible result. Item verdict and icon work belongs to the row builder.
final class PaletteRow {
  const PaletteRow._(
    this.id,
    this.label, {
    this.secondary,
    this.detail,
    this.keycap,
    this.matchStart = -1,
  });

  /// Confirms this row without depending on its position.
  final PaletteId id;

  /// Displayed name or action text.
  final String label;

  /// The kind, area or trader shown alongside the name.
  final String? secondary;

  /// Additional text trailing the row, such as a quest's map.
  final String? detail;

  /// The binding shown instead of trailing text for a keyed command.
  final String? keycap;

  /// Offset of the match in the label; negative for an alias or empty query.
  final int matchStart;
}

/// The capped output of a group and its exact underlying match count.
final class PalettePage {
  const PalettePage._(
    this.rows, {
    this.matchCount = 0,
    this.loading = false,
    this.refine = false,
  });

  /// Keyboard-selectable rows, including recovery and expansion.
  final List<PaletteRow> rows;

  /// Matches before applying the display limit.
  final int matchCount;

  /// This group has no rows yet and is waiting for its source.
  final bool loading;

  /// An expanded group has more than 200 matches.
  final bool refine;
}

/// Borrows an owner's accepted source and projects metadata only for kept rows.
final class PaletteSource<T> {
  /// Reads [entries] and decorates only the retained results.
  const PaletteSource(
    this.entries, {
    required this.idOf,
    required this.labelOf,
    this.aliasOf,
    this.alsoMatches,
    this.secondaryOf,
    this.detailOf,
    this.keycapOf,
    this.mode,
    this.status = PaletteSourceStatus.ready,
  });

  final Iterable<T> entries;
  final String Function(T) idOf;
  final String Function(T) labelOf;
  final String? Function(T)? aliasOf;
  final String? Function(T)? detailOf;

  /// Optional secondary alias test, called only after name, ID and alias miss.
  final bool Function(T, String needle)? alsoMatches;
  final String? Function(T)? secondaryOf;
  final String? Function(T)? keycapOf;
  final GameMode? mode;
  final PaletteSourceStatus status;

  PalettePage _search(PaletteGroup group, String needle, bool expanded) {
    final limit = expanded ? 200 : 8;
    final kept = <_Ranked<T>>[];
    var count = 0;
    var hasData = false;
    for (final entry in entries) {
      final label = labelOf(entry);
      if (label.trim().isEmpty) continue;
      hasData = true;
      if (needle.isEmpty) {
        count++;
        if (kept.length < limit) {
          kept.add((entry, label, '', idOf(entry), 0, -1));
        }
        continue;
      }
      final folded = label.toLowerCase();
      final start = folded.indexOf(needle);
      final id = idOf(entry);
      final rank = switch (start) {
        0 when folded == needle => 0,
        0 => 1,
        > 0 => 2,
        _
            when id.toLowerCase().contains(needle) ||
                (aliasOf?.call(entry)?.toLowerCase().contains(needle) ??
                    false) ||
                alsoMatches?.call(entry, needle) == true =>
          3,
        _ => -1,
      };
      if (rank == -1) continue;
      count++;
      if (kept.length == limit && _compare(rank, folded, id, kept.last) >= 0) {
        continue;
      }
      var low = 0;
      var high = kept.length;
      while (low < high) {
        final middle = (low + high) ~/ 2;
        if (_compare(rank, folded, id, kept[middle]) < 0) {
          high = middle;
        } else {
          low = middle + 1;
        }
      }
      if (kept.length == limit) kept.removeLast();
      kept.insert(low, (entry, label, folded, id, rank, start));
    }
    if (!hasData) {
      return switch (status) {
        PaletteSourceStatus.loading => const PalettePage._([], loading: true),
        PaletteSourceStatus.failed => PalettePage._([
          PaletteRow._((
            group: group,
            mode: mode,
            role: PaletteRowRole.recover,
            value: '',
          ), '${group.label} could not be loaded · open Item and map data'),
        ]),
        PaletteSourceStatus.ready => const PalettePage._([]),
      };
    }
    return PalettePage._(
      List.unmodifiable([
        for (final (entry, label, _, id, _, start) in kept)
          PaletteRow._(
            (group: group, mode: mode, role: PaletteRowRole.match, value: id),
            label,
            matchStart: start,
            secondary: secondaryOf?.call(entry),
            detail: detailOf?.call(entry),
            keycap: keycapOf?.call(entry),
          ),
        if (count > limit && !expanded)
          PaletteRow._((
            group: group,
            mode: mode,
            role: PaletteRowRole.showAll,
            value: '',
          ), 'Show all ${formatCount(count)}'),
      ]),
      matchCount: count,
      refine: expanded && count > limit,
    );
  }
}

typedef _Ranked<T> = (T, String, String, String, int, int);

int _compare(int rank, String label, String id, _Ranked<Object?> other) {
  final byRank = rank.compareTo(other.$5);
  if (byRank != 0) return byRank;
  final byLabel = label.compareTo(other.$3);
  return byLabel != 0 ? byLabel : id.compareTo(other.$4);
}

/// Search and highlight state for one open palette. Navigation does not rescan.
final class PaletteResults {
  static const _empty = PalettePage._([]);
  final _pages = List.filled(PaletteGroup.values.length, _empty);
  final _expanded = <PaletteGroup>{};
  Map<PaletteGroup, PaletteSource<Object?>> _sources = const {};
  String _query = '';
  String _needle = '';
  PaletteId? _active;

  /// The unmodified input text.
  String get query => _query;

  /// The trimmed lowercase text used for matching.
  String get needle => _needle;

  /// The highlighted identity, or null if nothing can be run.
  PaletteId? get active => _active;

  /// The current results and display state for one group.
  PalettePage operator [](PaletteGroup group) => _pages[group.index];

  /// The rows in traversal order without headings or other informational text.
  Iterable<PaletteRow> get runnable sync* {
    for (final page in _pages) {
      yield* page.rows;
    }
  }

  /// Search current sources again without losing a still-visible row.
  void refresh(Map<PaletteGroup, PaletteSource<Object?>> sources) {
    _sources = sources;
    _rebuild();
  }

  /// Editing the query collapses every group.
  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _needle = value.trim().toLowerCase();
    _expanded.clear();
    _rebuild();
  }

  /// Includes up to 200 rows and highlights the first newly shown match.
  void expand(PaletteGroup group) {
    final previous = this[group];
    if (previous.rows.lastOrNull?.id.role != PaletteRowRole.showAll) return;
    _expanded.add(group);
    _buildGroup(group);
    final firstNew = previous.rows.length - 1;
    final rows = this[group].rows;
    _active = firstNew < rows.length
        ? rows[firstNew].id
        : runnable.firstOrNull?.id;
  }

  /// Looks up a still-visible identity rather than an old result position.
  PaletteRow? lookup(PaletteId id) {
    for (final row in this[id.group].rows) {
      if (row.id == id) return row;
    }
    return null;
  }

  /// Highlights a listed row without re-running the search.
  void highlight(PaletteId id) {
    if (lookup(id) != null) _active = id;
  }

  /// Moves one or more rows in either direction, wrapping at both ends.
  void move(int delta) {
    var count = 0;
    var index = -1;
    for (final row in runnable) {
      if (row.id == _active) index = count;
      count++;
    }
    if (count == 0) return;
    _active = runnable.elementAt((index + delta) % count).id;
  }

  void _rebuild() {
    for (final group in PaletteGroup.values) {
      _buildGroup(group);
    }
    final active = _active;
    if (active == null || lookup(active) == null) {
      _active = runnable.firstOrNull?.id;
    }
  }

  void _buildGroup(PaletteGroup group) {
    final source = _sources[group];
    _pages[group.index] =
        source == null || (_needle.isEmpty && group != PaletteGroup.commands)
        ? _empty
        : source._search(group, _needle, _expanded.contains(group));
  }
}
