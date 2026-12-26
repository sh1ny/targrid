import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _banned = <String>[
  'OpenProcess',
  'ReadProcessMemory',
  'WriteProcessMemory',
  'CreateRemoteThread',
  'SendInput',
  'PostMessage',
  'SendMessage',
  'PrintWindow',
  'SetWindowsHookEx',
  'WH_MOUSE_LL',
  'WH_MOUSE',
  'WH_KEYBOARD_LL',
  'WH_KEYBOARD',
  'RegisterHotKey',
  'UnregisterHotKey',
  'GetAsyncKeyState',
  'GetKeyState',
  'GetKeyboardState',
  'keybd_event',
  'RegisterRawInputDevices',
  'GetRawInputData',
  'GetRawInputBuffer',
  'GetForegroundWindow',
  'FindWindow',
  'EnumWindows',
  'GetWindowThreadProcessId',
  'SetWinEventHook',
  'GetWindowDC',
  'BitBlt',
  'StretchBlt',
  'IDXGIOutputDuplication',
  'DuplicateOutput',
  'GraphicsCaptureItem',
  'IGraphicsCaptureItemInterop',
  'CreateForWindow',
  'CreateForMonitor',
];

final _rawPrefix = RegExp(r'(?:^|[^A-Za-z0-9_])(?:u8|[LuU])?R$');
final _numberStart = RegExp(r'(?:^|[^A-Za-z0-9_.])[0-9][A-Za-z0-9_.]*$');

/// Removes C/C++ and Dart comments so prose such as "never calls OpenProcess"
/// does not count as a call. It lexes string, character and raw string
/// literals, so a comment marker inside a literal cannot hide the code after
/// it, and keeps their contents, so `GetProcAddress("OpenProcess")` or
/// `DynamicLibrary.open('blackgrid_capture.dll')` is still caught.
String stripComments(String source) {
  final out = StringBuffer();
  final n = source.length;
  var i = 0;
  while (i < n) {
    final c = source[i];
    final next = i + 1 < n ? source[i + 1] : '';
    if (c == '/' && next == '/') {
      while (i < n && source[i] != '\n') {
        i++;
      }
      out.write(' ');
    } else if (c == '/' && next == '*') {
      final end = source.indexOf('*/', i + 2);
      i = end < 0 ? n : end + 2;
      out.write(' ');
    } else if (c == '"' && _rawPrefix.hasMatch(source.substring(0, i))) {
      // R"delim( ... )delim"
      final open = source.indexOf('(', i + 1);
      final delim = open < 0 ? '' : source.substring(i + 1, open);
      final close = open < 0 ? -1 : source.indexOf(')$delim"', open + 1);
      final end = close < 0 ? n : close + delim.length + 2;
      out.write(source.substring(i, end));
      i = end;
    } else if (c == '"' ||
        (c == "'" && !_numberStart.hasMatch(source.substring(0, i)))) {
      // An ordinary string or character literal, up to its unescaped closing
      // quote. A C++14 digit separator such as 1'000 opens no literal.
      var j = i + 1;
      while (j < n && source[j] != c && source[j] != '\n') {
        j += source[j] == r'\' ? 2 : 1;
      }
      final end = j < n ? j + 1 : n;
      out.write(source.substring(i, end));
      i = end;
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

final _bannedPattern = RegExp(
  r'\b(?:' +
      _banned.join('|') +
      r')[AW]?\b|\bbgc_[A-Za-z0-9_]+\b|blackgrid_capture(?:\.dll)?',
  caseSensitive: true,
);

final _captureDllInsensitive = RegExp(
  r'blackgrid_capture(?:\.dll)?',
  caseSensitive: false,
);

/// The two internal UI-thread notifications in the Windows runner, allowed
/// only in their own file with their own message constant and window target.
final _allowedInternalPostMessage = <String, RegExp>{
  'windows/runner/audio_channel.cpp': RegExp(
    r'^\s*\(\s*shared->window\s*,\s*kAudioChannelMessage\s*,',
  ),
  'windows/runner/recycle_channel.cpp': RegExp(
    r'^\s*\(\s*shared->window\s*,\s*kRecycleChannelMessage\s*,',
  ),
};

/// The banned identifiers (and A/W variants), retired `bgc_*` ABI identifiers,
/// and retired `blackgrid_capture` references in [source], outside comments.
List<String> bannedIdentifiers(String source, {String? relativePath}) {
  final stripped = stripComments(source);
  final normalizedPath = relativePath?.replaceAll('\\', '/');
  final allowedPost = normalizedPath == null
      ? null
      : _allowedInternalPostMessage[normalizedPath];
  final hits = <String>[];
  for (final m in _bannedPattern.allMatches(stripped)) {
    final token = m.group(0)!;
    if (token == 'PostMessage' &&
        allowedPost != null &&
        allowedPost.hasMatch(stripped.substring(m.end))) {
      continue;
    }
    hits.add(token);
  }
  for (final m in _captureDllInsensitive.allMatches(stripped)) {
    final token = m.group(0)!;
    if (token != token.toLowerCase()) {
      hits.add(token);
    }
  }
  return hits;
}

/// Returns `file: identifier` findings for banned APIs and retired capture
/// lookups in the C/C++ sources under [dir]. `null` means no source was found.
List<String>? auditSources(Directory dir, {String? rootPath}) {
  if (!dir.existsSync()) return null;
  final base = (rootPath ?? dir.path).replaceAll('\\', '/');
  final files = <File>[];
  void walk(Directory current) {
    for (final entity in current.listSync(followLinks: false)) {
      if (entity is Link) continue;
      final norm = entity.path.replaceAll('\\', '/');
      if (entity is Directory) {
        if (norm.endsWith('/ephemeral') || norm.endsWith('/build')) continue;
        walk(entity);
      } else if (entity is File) {
        final lower = norm.toLowerCase();
        if (lower.endsWith('.c') ||
            lower.endsWith('.cc') ||
            lower.endsWith('.cpp') ||
            lower.endsWith('.h') ||
            lower.endsWith('.hpp')) {
          files.add(entity);
        }
      }
    }
  }

  walk(dir);
  if (!files.any((f) {
    final lower = f.path.toLowerCase();
    return lower.endsWith('.cpp') ||
        lower.endsWith('.cc') ||
        lower.endsWith('.c');
  })) {
    return null;
  }
  final findings = <String>[];
  for (final file in files) {
    final norm = file.path.replaceAll('\\', '/');
    final rel = norm.startsWith('$base/')
        ? norm.substring(base.length + 1)
        : file.uri.pathSegments.last;
    for (final name in bannedIdentifiers(
      file.readAsStringSync(),
      relativePath: rel,
    )) {
      findings.add('$rel: $name');
    }
  }
  return findings;
}

/// Audits all first-party product sources (`windows/` C/C++, `lib/` Dart),
/// build configuration (`windows/CMakeLists.txt`, `mise.toml`), and absence of
/// retired capture directories under [rootDir]. Fails closed on missing roots.
List<String> auditProductTree(String rootDir) {
  final root = rootDir.replaceAll('\\', '/');
  final findings = <String>[];

  final windowsDir = Directory('$root/windows');
  final libDir = Directory('$root/lib');
  final cmakeFile = File('$root/windows/CMakeLists.txt');
  final miseFile = File('$root/mise.toml');

  if (!windowsDir.existsSync()) findings.add('missing root: windows/');
  if (!libDir.existsSync()) findings.add('missing root: lib/');
  if (!cmakeFile.existsSync()) {
    findings.add('missing root: windows/CMakeLists.txt');
  }
  if (!miseFile.existsSync()) findings.add('missing root: mise.toml');
  if (findings.isNotEmpty) return findings;

  if (Directory('$root/windows/capture').existsSync()) {
    findings.add('retired directory still present: windows/capture');
  }
  if (Directory('$root/lib/data/capture').existsSync()) {
    findings.add('retired directory still present: lib/data/capture');
  }

  final nativeFindings = auditSources(windowsDir, rootPath: root);
  if (nativeFindings == null) {
    findings.add('no C/C++ sources found under windows/');
  } else {
    findings.addAll(nativeFindings);
  }

  final dartFiles = <File>[];
  for (final entity in libDir.listSync(recursive: true, followLinks: false)) {
    if (entity is File && entity.path.endsWith('.dart')) {
      dartFiles.add(entity);
    }
  }
  if (dartFiles.isEmpty) {
    findings.add('no Dart sources found under lib/');
  } else {
    for (final file in dartFiles) {
      final norm = file.path.replaceAll('\\', '/');
      final rel = norm.substring(root.length + 1);
      for (final name in bannedIdentifiers(
        file.readAsStringSync(),
        relativePath: rel,
      )) {
        findings.add('$rel: $name');
      }
    }
  }

  final cmakeText = cmakeFile.readAsStringSync();
  for (final pattern in [
    RegExp(r'add_subdirectory\s*\(\s*"?capture"?\s*\)', caseSensitive: false),
    RegExp(r'blackgrid_capture', caseSensitive: false),
  ]) {
    if (pattern.hasMatch(cmakeText)) {
      findings.add('windows/CMakeLists.txt: ${pattern.pattern}');
    }
  }

  final miseText = miseFile.readAsStringSync();
  for (final token in [
    'capture:selftest',
    'capture:unittest',
    'windows/capture',
  ]) {
    if (miseText.contains(token)) {
      findings.add('mise.toml: $token');
    }
  }

  return findings;
}

/// Disallowed activation/native capture files and symbols that must never be
/// reachable from `lib/main.dart`, UI, bootstrap, or `AppServices`.
const disallowedReachableFiles = <String>{
  'lib/application/scan_coordinator.dart',
  'lib/data/capture/capture_native.dart',
  'lib/data/capture/capture_service.dart',
  'lib/data/capture/input_trigger_source.dart',
  'lib/data/capture/capture_policy.dart',
};

final _disallowedSymbols = RegExp(
  r'\b(InputTriggerSource|ScanCoordinator|openDefaultScanCapture|'
  r'openDefaultScanPlatform|openDefaultScanVision|'
  r'openDefaultFrameRegistry|openDefaultNativeCapturePlatform)\b',
);

final _directivePattern = RegExp(
  r'''(?:import|export|part)\s+['"]([^'"]+)['"]'''
  r'''(?:\s+if\s*\([^)]+\)\s*['"]([^'"]+)['"])*''',
);

final _conditionalUriPattern = RegExp(r'''if\s*\([^)]+\)\s*['"]([^'"]+)['"]''');

/// Resolves all local `lib/...` Dart files reachable from [roots] via `import`,
/// `export`, `part`, and conditional `if (...)` branches.
Set<String> collectReachableDartFiles(
  Iterable<String> roots, {
  String rootDir = '.',
  String packageName = 'targrid',
}) {
  final visited = <String>{};
  final queue = <String>[for (final root in roots) root.replaceAll('\\', '/')];
  while (queue.isNotEmpty) {
    final current = queue.removeLast();
    if (!visited.add(current)) continue;
    final file = File('$rootDir/$current');
    if (!file.existsSync()) continue;
    final source = stripComments(file.readAsStringSync());
    final dir = current.contains('/')
        ? current.substring(0, current.lastIndexOf('/'))
        : '';
    for (final match in _directivePattern.allMatches(source)) {
      final uris = <String>[
        match.group(1)!,
        for (final cond in _conditionalUriPattern.allMatches(match.group(0)!))
          cond.group(1)!,
      ];
      for (final uri in uris) {
        final resolved = _resolveLocalUri(uri, dir, packageName);
        if (resolved != null && !visited.contains(resolved)) {
          queue.add(resolved);
        }
      }
    }
  }
  return visited;
}

String? _resolveLocalUri(String uri, String fromDir, String packageName) {
  if (uri.startsWith('dart:')) return null;
  if (uri.startsWith('package:')) {
    final prefix = 'package:$packageName/';
    if (!uri.startsWith(prefix)) return null;
    return 'lib/${uri.substring(prefix.length)}';
  }
  final parts = <String>[
    if (fromDir.isNotEmpty) ...fromDir.split('/'),
    ...uri.split('/'),
  ];
  final normalized = <String>[];
  for (final part in parts) {
    if (part.isEmpty || part == '.') continue;
    if (part == '..') {
      if (normalized.isNotEmpty) normalized.removeLast();
    } else {
      normalized.add(part);
    }
  }
  return normalized.join('/');
}

Directory _createCleanProductTree() {
  final tmp = Directory.systemTemp.createTempSync('targrid_src_audit_');
  File('${tmp.path}/windows/CMakeLists.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('add_subdirectory("runner")\n');
  File('${tmp.path}/windows/runner/main.cpp')
    ..createSync(recursive: true)
    ..writeAsStringSync('int main() { return 0; }\n');
  File('${tmp.path}/lib/main.dart')
    ..createSync(recursive: true)
    ..writeAsStringSync('void main() {}\n');
  File('${tmp.path}/mise.toml')
    ..createSync(recursive: true)
    ..writeAsStringSync('[tasks.test]\nrun = "flutter test"\n');
  return tmp;
}

void main() {
  group('capture source audit', () {
    test('no capture code or build targets remain', () {
      final findings = auditProductTree('.');
      expect(findings, isEmpty);
    });

    test('the audit is not vacuous and detects a banned call', () {
      final tmp = Directory.systemTemp.createTempSync('targrid_audit_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      expect(auditSources(tmp), isNull);
      File('${tmp.path}/a.cpp').writeAsStringSync(
        '// OpenProcess in a comment is fine\nvoid f(){ SendMessageW(0,0,0,0); }',
      );
      expect(auditSources(tmp), ['a.cpp: SendMessageW']);
      File('${tmp.path}/a.cpp')
          .writeAsStringSync('void f(){ PostThreadMessageW(0,0,0,0); }');
      expect(auditSources(tmp), isEmpty);

      // Missing roots fail closed.
      final empty = Directory.systemTemp.createTempSync('targrid_missing_');
      addTearDown(() => empty.deleteSync(recursive: true));
      expect(auditProductTree(empty.path), isNotEmpty);
    });

    test('unused hook or hotkey fails the source audit', () {
      final tmp = _createCleanProductTree();
      addTearDown(() => tmp.deleteSync(recursive: true));
      expect(auditProductTree(tmp.path), isEmpty);

      // Unreferenced C++ file in an unused subdirectory.
      final dormant = File('${tmp.path}/windows/dormant/hook.cpp')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'HHOOK h = SetWindowsHookExW(WH_MOUSE_LL, proc, mod, 0);\n'
          'RegisterHotKey(0, 1, MOD_NOREPEAT, VK_F9);\n',
        );
      expect(
        auditProductTree(tmp.path),
        containsAll([
          'windows/dormant/hook.cpp: SetWindowsHookExW',
          'windows/dormant/hook.cpp: WH_MOUSE_LL',
          'windows/dormant/hook.cpp: RegisterHotKey',
        ]),
      );
      dormant.deleteSync();

      // Keyboard hooks, key-state reads, and raw input remain banned.
      const calls = <String>[
        'WH_KEYBOARD_LL',
        'WH_KEYBOARD',
        'GetAsyncKeyState',
        'GetKeyState',
        'GetKeyboardState',
        'keybd_event',
        'RegisterRawInputDevices',
        'GetRawInputData',
        'GetRawInputBuffer',
        'SendInput',
      ];
      for (final name in calls) {
        expect(bannedIdentifiers('x = $name(1);'), [name], reason: name);
      }
    });

    test('unreachable pixel copy and DLL lookup fail the audit', () {
      final tmp = _createCleanProductTree();
      addTearDown(() => tmp.deleteSync(recursive: true));
      expect(auditProductTree(tmp.path), isEmpty);

      // Unreferenced C++ file with pixel copy and window-inspection probes.
      File('${tmp.path}/windows/unused/grab.cpp')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'HWND w = GetForegroundWindow();\n'
          'HWND f = FindWindowW(nullptr, L"EscapeFromTarkov");\n'
          'EnumWindows(cb, 0);\n'
          'GetWindowThreadProcessId(f, &pid);\n'
          'SetWinEventHook(EVENT_MIN, EVENT_MAX, nullptr, cb, 0, 0, 0);\n'
          'HDC dc = GetWindowDC(w);\n'
          'BitBlt(dst, 0, 0, 10, 10, dc, 0, 0, SRCCOPY);\n',
        );
      // Unreferenced Dart file loading the retired DLL and ABI prefix.
      File('${tmp.path}/lib/dormant_loader.dart').writeAsStringSync(
        "final lib = DynamicLibrary.open('BLACKGRID_CAPTURE.DLL');\n"
        "final fn = lib.lookup('bgc_capture');\n",
      );

      final findings = auditProductTree(tmp.path);
      expect(
        findings,
        containsAll([
          'windows/unused/grab.cpp: GetForegroundWindow',
          'windows/unused/grab.cpp: FindWindowW',
          'windows/unused/grab.cpp: EnumWindows',
          'windows/unused/grab.cpp: GetWindowThreadProcessId',
          'windows/unused/grab.cpp: SetWinEventHook',
          'windows/unused/grab.cpp: GetWindowDC',
          'windows/unused/grab.cpp: BitBlt',
          'lib/dormant_loader.dart: BLACKGRID_CAPTURE.DLL',
          'lib/dormant_loader.dart: bgc_capture',
        ]),
      );

      // Bare 'bgc' or unrelated words are not flagged; full bgc_* prefix is.
      expect(bannedIdentifiers('final bgc = 1; final subgc_x = 2;'), isEmpty);
      expect(bannedIdentifiers('bgc_hook_start();'), ['bgc_hook_start']);

      // Internal PostMessage is permitted only in its two files and messages.
      expect(
        bannedIdentifiers(
          '::PostMessage(shared->window, kAudioChannelMessage, 0, 0);',
          relativePath: 'windows/runner/audio_channel.cpp',
        ),
        isEmpty,
      );
      expect(
        bannedIdentifiers(
          'PostMessage(shared->window, kRecycleChannelMessage, 0, 0);',
          relativePath: 'windows/runner/recycle_channel.cpp',
        ),
        isEmpty,
      );
      expect(
        bannedIdentifiers(
          'PostMessage(otherWindow, WM_USER, 0, 0);',
          relativePath: 'windows/runner/audio_channel.cpp',
        ),
        ['PostMessage'],
      );
      expect(
        bannedIdentifiers(
          'PostMessage(shared->window, kAudioChannelMessage, 0, 0);',
          relativePath: 'windows/runner/other.cpp',
        ),
        ['PostMessage'],
      );
    });

    test('comment markers inside literals do not hide a banned call', () {
      // Each line hides OpenProcess from a regex comment stripper.
      const sources = <String>[
        r'const char* s = "//"; OpenProcess(0, 0, 0);',
        r'const char* s = "/*"; OpenProcess(0, 0, 0); // */',
        r'''char q = '"'; const char* s = "//"; OpenProcess(0, 0, 0);''',
        r'auto s = R"x(" // )x"; OpenProcess(0, 0, 0);',
        r'auto s = u8R"(/*)"; OpenProcess(0, 0, 0); /* x */',
        r'const char* s = "a\"//"; OpenProcess(0, 0, 0);',
      ];
      for (final source in sources) {
        expect(bannedIdentifiers(source), ['OpenProcess'], reason: source);
      }
    });

    test('real comments are still ignored and literals still scanned', () {
      expect(
        bannedIdentifiers('/* OpenProcess */ int x; // SendInput'),
        isEmpty,
      );
      expect(bannedIdentifiers('GetProcAddress(m, "OpenProcess");'), [
        'OpenProcess',
      ]);
    });

    test('every app route excludes trigger and capture activation', () {
      final uiFiles = Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .map((f) => f.path.replaceAll('\\', '/'))
          .toList();
      final roots = <String>[
        'lib/main.dart',
        'lib/application/app_services.dart',
        ...uiFiles,
      ];
      final reachable = collectReachableDartFiles(roots);
      expect(reachable, isNotEmpty);

      // Positive image route proof: the app reaches screenshot_scanner and
      // owned-image vision_service, so the traversal is not vacuous.
      expect(reachable, contains('lib/application/screenshot_scanner.dart'));
      expect(reachable, contains('lib/data/vision/vision_service.dart'));
      expect(reachable, contains('lib/data/vision/vision_image.dart'));

      // No disallowed file or any lib/data/capture/ file is reachable.
      final badFiles = <String>[];
      final badSymbols = <String>[];
      for (final path in reachable) {
        if (disallowedReachableFiles.contains(path) ||
            path.startsWith('lib/data/capture/')) {
          badFiles.add(path);
        }
        final source = stripComments(File(path).readAsStringSync());
        for (final match in _disallowedSymbols.allMatches(source)) {
          badSymbols.add('$path: ${match.group(0)}');
        }
      }
      expect(badFiles, isEmpty);
      expect(badSymbols, isEmpty);

      // Planted synthetic transitive export violation proves the graph check
      // catches hidden re-exports.
      final tmp = Directory.systemTemp.createTempSync('targrid_graph_audit_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      File('${tmp.path}/lib/main.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync("import 'mid.dart';");
      File('${tmp.path}/lib/mid.dart').writeAsStringSync(
        "export 'package:targrid/data/capture/capture_service.dart';",
      );
      File('${tmp.path}/lib/data/capture/capture_service.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync('class CaptureService {}');
      final syntheticReachable = collectReachableDartFiles(const [
        'lib/main.dart',
      ], rootDir: tmp.path);
      expect(
        syntheticReachable,
        contains('lib/data/capture/capture_service.dart'),
      );
    });
  });
}
