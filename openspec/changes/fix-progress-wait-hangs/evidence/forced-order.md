# Forced-order proof

Each of the eight tests below forces the order that hung in CI: a `runAsync`
callback joins work that a mounted widget started in the fake-async test zone
before any frame has let that work continue.

- Quest map read: `QuestMapReadHold`.
- Settings writer: `holdSettingsWriterInTestZone`.
- Progress queue: `queueProgressInTestZone`.

Local runs on 2026-12-18 used Flutter 3.50.3 (`mise.toml`).

## Red: stock binding

To get the stock binding, `test/ui/flutter_test_config.dart` was swapped for
one that only sets `AutomatedTestWidgetsFlutterBinding.defaultTestTimeout`
to 60 s, a hang guard in place of the 10-minute default. Each test ran on its
own with `flutter test <file> --plain-name "<name>"`.

| Test | File | Result |
|---|---|---|
| Picking a raid alternate after the popup closes (scanner) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Picking a raid alternate after the popup closes (tree) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Map action with no marker on the destination (row) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Map action with no marker on the destination (inspector) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Map action with no marker on the destination (Next raid) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Mode switches while catalog or progress reads are pending | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| Compact Inspector fits its Kappa label at 1.0 (#251) | test/ui/shell_quest_list_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |
| the answer, verdict and reason group the same prices (#255) | test/ui/shell_test.dart | exit 1: TimeoutException after 0:01:00, "Reentrant call to runAsync() denied." |

The first five are the CI cases that join the quest map read; the hold
asserts that the shell's read reached it (`entered == 1`).

## Green: frame-driving binding

`flutter test test/ui/shell_quest_list_test.dart test/ui/shell_test.dart`
with the committed `test/ui/flutter_test_config.dart` gave exit 0 and
`+118: All tests passed!`, all eight tests above included.

## Full suite

On commit `bc7ed35`, after the gaming check:

- `mise run analyze`: No issues found.
- `mise run test`: `+4685 ~2: All tests passed!`, and targrid_progress `+166: All tests passed!`.
