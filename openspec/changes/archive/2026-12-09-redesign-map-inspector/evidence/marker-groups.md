# Marker group chips (2.1–2.2)

- Before implementation, the expected chips, their counts and the help line were absent.
- `test/ui/marker_preferences_test.dart` and `test/ui/map_answer_card_test.dart` passed together (61 tests). A held write disabled the group and detail controls without changing the last saved state. A failed write left that state in place and the next press succeeded. The fixtures also checked Space activation, assistive state and the order of the no-fit summary and chips.
