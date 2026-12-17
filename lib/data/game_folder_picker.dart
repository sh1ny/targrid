import 'package:flutter/services.dart';

const _channel = MethodChannel('blackgrid/game_folders');

/// Shows a Windows folder chooser, returning null when the player cancels.
Future<String?> pickGameFolder() => _channel.invokeMethod<String>('pickFolder');
