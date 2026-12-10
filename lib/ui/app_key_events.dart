import 'package:flutter/services.dart';

/// The stored name for a physical app binding's logical key.
String appKeyToken(LogicalKeyboardKey key) => switch (key) {
  LogicalKeyboardKey.home => 'Home',
  LogicalKeyboardKey.pageUp => 'Page Up',
  LogicalKeyboardKey.pageDown => 'Page Down',
  _ => key.keyLabel.toUpperCase(),
};

/// Whether a shortcut may treat the event as an ordinary unmodified key.
bool get appKeyHasModifiers {
  final keyboard = HardwareKeyboard.instance;
  return keyboard.isControlPressed ||
      keyboard.isAltPressed ||
      keyboard.isMetaPressed ||
      keyboard.isShiftPressed;
}
