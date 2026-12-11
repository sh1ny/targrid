import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:targrid/application/release_awareness.dart';
import 'package:targrid/data/release_awareness_store.dart';
import 'package:test/test.dart';

final _epoch = DateTime.utc(2026, 12, 11);
const _day = Duration(days: 1);

class _Store implements ReleaseAwarenessStore {
  String? tag;
  String? readVersion;
  DateTime? lastAttempt;
  bool refuse = false;
  bool refuseAcknowledgement = false;
  Completer<void>? holdReservation;
  bool Function() consent = () => true;
  int resultWrites = 0;

  @override
  Future<ReleaseProfile> read() async =>
      (verifiedTag: tag, readVersion: readVersion);

  @override
  Future<ReleaseReservation> reserve(DateTime now) async {
    await holdReservation?.future;
    if (refuse) throw const FormatException('unreadable reservation');
    if (!consent()) return (claimed: false, nextAt: null);
    final next = lastAttempt?.add(_day);
    if (next != null && now.isBefore(next)) {
      return (claimed: false, nextAt: next);
    }
    lastAttempt = now;
    return (claimed: true, nextAt: now.add(_day));
  }

  @override
  Future<bool> saveVerifiedTag(DateTime attempt, String value) async {
    ++resultWrites;
    if (!consent() || attempt != lastAttempt) return false;
    tag = value;
    return true;
  }

  @override
  Future<String> markNotesRead(String version) async {
    if (refuseAcknowledgement) throw StateError('read marker not saved');
    return readVersion = version;
  }
}

class _Rig {
  _Rig(
    this.clock, {
    String version = '0.12.0+500',
    bool enabled = false,
    _Store? persisted,
    String? notes = 'Installed notes.',
  }) : enabled = ValueNotifier(enabled),
       store = persisted ?? _Store() {
    store.consent = () => this.enabled.value;
    release = ReleaseAwareness(
      store: store,
      consentChanges: this.enabled,
      optedIn: () => this.enabled.value,
      appVersion: version,
      clock: () => _epoch.add(clock.elapsed),
      loadNotes: (_) async => notes,
      latestTag: (abort) {
        final result = Completer<String?>();
        results.add(result);
        unawaited(
          abort.then((_) {
            aborted++;
          }),
        );
        return result.future;
      },
    );
  }

  final FakeAsync clock;
  final ValueNotifier<bool> enabled;
  final _Store store;
  final results = <Completer<String?>>[];
  int aborted = 0;
  late final ReleaseAwareness release;

  void start() {
    release.start();
    clock.flushMicrotasks();
  }

  void settle(String? tag) {
    results.last.complete(tag);
    clock.flushMicrotasks();
  }
}

void main() {
  test(
    'A committed opt-in admits one attempt and schedules the next daily slot',
    () {
      fakeAsync((clock) {
        final rig = _Rig(clock)..start();
        expect(rig.results, isEmpty);
        rig.enabled.value = true;
        clock.flushMicrotasks();
        expect(rig.results, hasLength(1));
        expect(rig.store.lastAttempt, _epoch);
        rig.settle('v0.13.0');
        expect(rig.release.availableTag, 'v0.13.0');
        clock.elapse(_day - const Duration(milliseconds: 1));
        expect(rig.results, hasLength(1));
        clock.elapse(const Duration(milliseconds: 1));
        expect(rig.results, hasLength(2));
        unawaited(rig.release.close());
        clock.flushMicrotasks();
      });
    },
  );

  test(
    'Default, saved off, refused on and unstamped builds never contact GitHub',
    () {
      fakeAsync((clock) {
        for (final (version, enabled) in [
          ('0.12.0+500', false),
          ('dev', true),
          ('0.12.0', true),
        ]) {
          final rig = _Rig(clock, version: version, enabled: enabled)..start();
          clock.elapse(_day * 2);
          expect(rig.results, isEmpty);
          unawaited(rig.release.close());
        }
        clock.flushMicrotasks();
      });
    },
  );

  test('A failed reservation never sends a request', () {
    fakeAsync((clock) {
      final rig = _Rig(clock, enabled: true)..store.refuse = true;
      rig.start();
      clock.elapse(const Duration(hours: 23));
      expect(rig.results, isEmpty);
      rig.store.refuse = false;
      clock.elapse(const Duration(hours: 1));
      expect(rig.results, hasLength(1));
      unawaited(rig.release.close());
      clock.flushMicrotasks();
    });
  });

  test('Turning off aborts an owned request and preserves its slot', () {
    fakeAsync((clock) {
      final rig = _Rig(clock, enabled: true)..start();
      rig.enabled.value = false;
      clock.flushMicrotasks();
      expect(rig.aborted, 1);
      rig.enabled.value = true;
      rig.settle('v0.13.0');
      expect(rig.store.resultWrites, 0);
      expect(rig.release.availableTag, isNull);
      expect(rig.results, hasLength(1));
      clock.elapse(_day);
      expect(rig.results, hasLength(2));
      unawaited(rig.release.close());
      clock.flushMicrotasks();
    });
  });

  test('Close drains an admitted write and never publishes a late result', () {
    fakeAsync((clock) {
      final waiting = _Rig(clock, enabled: true)
        ..store.holdReservation = Completer<void>();
      waiting.start();
      var closed = false;
      unawaited(
        waiting.release.close().then((_) {
          closed = true;
        }),
      );
      clock.flushMicrotasks();
      expect(closed, isFalse);
      waiting.store.holdReservation!.complete();
      clock.flushMicrotasks();
      expect(closed, isTrue);
      expect(waiting.store.lastAttempt, _epoch);
      expect(waiting.results, isEmpty);
      final sent = _Rig(clock, enabled: true)..start();
      unawaited(sent.release.close());
      sent.settle('v0.13.0');
      expect(sent.aborted, 1);
      expect(sent.store.resultWrites, 0);
    });
  });

  test('The same final version outranks its installed beta', () {
    fakeAsync((clock) {
      final rig = _Rig(clock, enabled: true, version: '0.12.0-beta.2+500')
        ..start();
      rig.settle('v0.12.0');
      expect(rig.release.availableTag, 'v0.12.0');
      unawaited(rig.release.close());
      clock.flushMicrotasks();
    });
  });

  test(
    'Equal and older stable results replace a previously verified newer tag',
    () {
      fakeAsync((clock) {
        final rig = _Rig(clock, enabled: true)..store.tag = 'v0.13.0';
        rig.start();
        expect(rig.release.availableTag, 'v0.13.0');
        rig.settle('v0.12.0');
        expect(rig.release.availableTag, isNull);
        clock.elapse(_day);
        rig.settle('v0.11.0');
        expect(rig.store.tag, 'v0.11.0');
        expect(rig.release.availableTag, isNull);
        unawaited(rig.release.close());
        clock.flushMicrotasks();
      });
    },
  );

  test('Failed checks retain only the last verified tag', () {
    fakeAsync((clock) {
      final rig = _Rig(clock, enabled: true)..store.tag = 'v0.13.0';
      rig.start();
      rig.settle(null);
      expect(rig.release.availableTag, 'v0.13.0');
      expect(rig.store.resultWrites, 0);
      clock.elapse(const Duration(hours: 23));
      expect(rig.results, hasLength(1));
      unawaited(rig.release.close());
      clock.flushMicrotasks();
    });
  });

  test('Successful display acknowledges only this installed release across restart', () {
    fakeAsync((clock) {
      final store = _Store()..readVersion = '0.11.0';
      final rig = _Rig(clock, persisted: store)..start();
      expect(rig.release.notes, 'Installed notes.');
      expect(rig.release.hasUnreadNotes, isTrue);
      expect(store.readVersion, '0.11.0');
      rig.release.notesShown();
      clock.flushMicrotasks();
      expect(rig.release.hasUnreadNotes, isFalse);
      expect(store.readVersion, '0.12.0');
      unawaited(rig.release.close());
      clock.flushMicrotasks();
      final restarted = _Rig(clock, persisted: store)..start();
      expect(restarted.release.hasUnreadNotes, isFalse);
      unawaited(restarted.release.close());
      clock.flushMicrotasks();
    });
  });

  test('First install, older builds, build count and remote releases do not add a dot', () {
    fakeAsync((clock) {
      final store = _Store();
      for (final (version, notes) in [
        ('0.12.0+500', 'Initial notes.'),
        ('0.12.0+501', 'New build, same release.'),
        ('0.11.0+100', 'Older notes.'),
        ('0.13.0+504', null),
        ('dev', 'Not stamped.'),
      ]) {
        final rig = _Rig(
          clock,
          version: version,
          persisted: store,
          notes: notes,
        )..start();
        expect(rig.release.hasUnreadNotes, isFalse, reason: version);
        expect(store.readVersion, '0.12.0');
        unawaited(rig.release.close());
        clock.flushMicrotasks();
      }
      final rig = _Rig(clock, persisted: store, enabled: true)..start();
      rig.settle('v0.13.0');
      expect(rig.release.availableTag, 'v0.13.0');
      expect(rig.release.notes, 'Installed notes.');
      expect(rig.release.hasUnreadNotes, isFalse);
      unawaited(rig.release.close());
      clock.flushMicrotasks();
    });
  });

  test('A failed acknowledgement remains unread after restart', () {
    fakeAsync((clock) {
      final store = _Store()
        ..readVersion = '0.11.0'
        ..refuseAcknowledgement = true;
      final rig = _Rig(clock, persisted: store)..start();
      rig.release.notesShown();
      clock.flushMicrotasks();
      expect(rig.release.hasUnreadNotes, isTrue);
      unawaited(rig.release.close());
      clock.flushMicrotasks();
      store.refuseAcknowledgement = false;
      final restarted = _Rig(clock, persisted: store)..start();
      expect(restarted.release.hasUnreadNotes, isTrue);
      restarted.release.notesShown();
      clock.flushMicrotasks();
      expect(restarted.release.hasUnreadNotes, isFalse);
      unawaited(restarted.release.close());
      clock.flushMicrotasks();
    });
  });
}
