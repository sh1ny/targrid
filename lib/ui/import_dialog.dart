import 'package:material_ui/material_ui.dart';

import '../application/app_services.dart';
import '../data/database.dart';
import '../domain/import_preview.dart';
import '../domain/number_text.dart';
import 'labels.dart';
import 'ember/blackgrid_tokens.dart';
import 'ember/ember_tokens.dart';
import 'ember/theme_access.dart';
import 'ember/view_states.dart';
import 'settings/settings_row.dart';

Future<void> showLegacyImport(BuildContext context, AppServices services) =>
    showDialog<void>(
      context: context,
      builder: (context) => ImportDialog(services: services),
    );

class ImportDialog extends StatefulWidget {
  const ImportDialog({super.key, required this.services, this.reload});
  final AppServices services;

  /// Reloads the app after a committed import. Defaults to
  /// [AppServices.reloadAfterImport]; tests inject a failing one.
  final Future<void> Function()? reload;
  @override
  State<ImportDialog> createState() => _ImportDialogState();
}

enum _ImportOperation { preview, save, reload }

class _ImportDialogState extends State<ImportDialog> {
  final settingsPath = TextEditingController();
  final historyPath = TextEditingController();
  ImportPreview? preview;
  ({String title, String hint, EmberBannerTone tone})? issue;
  _ImportOperation? operation;
  bool get busy => operation != null;
  bool replace = false, imported = false;

  /// Whether the file fingerprint and the per-record lines show. Collapsed
  /// again whenever a preview is read.
  bool detailsExpanded = false;
  @override
  void dispose() {
    settingsPath.dispose();
    historyPath.dispose();
    super.dispose();
  }

  Future<void> readPreview() async {
    if (busy) return;
    setState(() {
      operation = _ImportOperation.preview;
      issue = null;
      preview = null;
      imported = false;
      detailsExpanded = false;
    });
    try {
      final result = await widget.services.importer.previewFiles(
        settingsPath: settingsPath.text.trim(),
        historyPath: historyPath.text.trim(),
      );
      if (mounted) setState(() => preview = result);
    } on FormatException catch (failure) {
      if (mounted) {
        setState(
          () => issue = (
            title: '${failure.message} Nothing was changed.',
            hint: 'Check the file and read the preview again.',
            tone: EmberBannerTone.error,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => issue = (
            title: 'That file could not be read. Nothing was changed.',
            hint: 'Check that you can open the file, then read the preview again.',
            tone: EmberBannerTone.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => operation = null);
    }
  }

  Future<void> commit() async {
    final candidate = preview;
    if (busy || candidate == null || candidate.alreadyImported) return;
    setState(() {
      operation = _ImportOperation.save;
      issue = null;
    });
    try {
      final bool preferencesReloaded;
      try {
        preferencesReloaded = await widget.services.settings.commitImport(
          candidate,
          replaceExisting: replace,
        );
      } catch (failure) {
        if (mounted) {
          setState(
            () => issue = switch (failure) {
              ImportAlreadyCommitted() => (
                title:
                    'These files were already imported. Nothing was changed.',
                hint: 'Read another preview to import different files.',
                tone: EmberBannerTone.warning,
              ),
              _ => (
                title: 'The import could not be saved. Nothing was changed.',
                hint: 'Check that Targrid can write its local data, then try Import now again.',
                tone: EmberBannerTone.error,
              ),
            },
          );
        }
        return;
      }
      // The import is saved from here on, so a failed reload must not say
      // that nothing changed.
      var reloaded = false;
      if (preferencesReloaded) {
        if (mounted) setState(() => operation = _ImportOperation.reload);
        try {
          await (widget.reload ?? widget.services.reloadAfterImport)();
          reloaded = true;
        } catch (_) {
          // The committed import is still present on disk.
        }
      }
      if (!reloaded) {
        if (mounted) {
          setState(() {
            preview = null;
            issue = (
              title: 'The import was saved, but Targrid could not reload it.',
              hint: 'Restart Targrid to see the imported data.',
              tone: EmberBannerTone.warning,
            );
          });
        }
        return;
      }
      if (mounted) {
        setState(() {
          imported = true;
          preview = null;
        });
      }
    } finally {
      if (mounted) setState(() => operation = null);
    }
  }

  /// The rows of the dialog body, each built only when the list scrolls to it,
  /// so a preview with many records builds nothing for its detail lines until
  /// Details is open and they come into view.
  List<WidgetBuilder> _rows(BuildContext context) {
    final ember = context.ember;
    final secondary = EmberType.label.copyWith(color: ember.inkSecondary);
    final candidate = preview;
    return [
      (_) => Text(
        'Enter the paths of the files you want to import. Targrid only reads them and never changes them. It does not look for files on its own and does not import tokens.',
        style: secondary,
      ),
      (_) => const SizedBox(height: EmberSpace.md),
      (_) => TextField(
        controller: settingsPath,
        enabled: !busy,
        onChanged: (_) => setState(() => preview = null),
        decoration: const InputDecoration(
          labelText: 'Settings file path (optional)',
        ),
      ),
      (_) => const SizedBox(height: EmberSpace.md),
      (_) => TextField(
        controller: historyPath,
        enabled: !busy,
        onChanged: (_) => setState(() => preview = null),
        decoration: const InputDecoration(
          labelText: 'History file path (optional)',
        ),
      ),
      (_) => const SizedBox(height: EmberSpace.md),
      (_) => Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: busy ? null : readPreview,
          icon: const Icon(Icons.preview_outlined),
          label: const Text('Read files and preview'),
        ),
      ),
      (_) => const SizedBox(height: EmberSpace.md),
      if (operation == _ImportOperation.preview)
        (_) => const Text('Reading preview…'),
      if (imported)
        (_) => Text(
          'Import finished; your files were not changed',
          style: EmberType.body.copyWith(color: context.blackgrid.okInk),
        ),
      if (candidate != null) ...[
        (_) => Text(
          candidate.alreadyImported
              ? 'These files were already imported.'
              : '${formatCount(candidate.accounting.length)} records found • '
                    '${formatCount(candidate.pins.length)} pins • '
                    '${formatCount(candidate.winningActivity.length)} history entries to keep',
          style: BlackgridType.heading.copyWith(color: ember.ink),
        ),
        (_) => const SizedBox(height: EmberSpace.sm),
        if (candidate.settings != null)
          (_) => Text(
            'Settings: ${modeLabel(candidate.settings!.mode)} • ${mapLabel(candidate.settings!.selectedMap)} • remember marker filters: ${candidate.settings!.saveMarkerFilters ? 'yes' : 'no'}',
          ),
        for (final p in candidate.pins)
          (_) => Text('Pin ${p.mapId}/${p.id} at (${p.x}, ${p.y})'),
        (_) => const SizedBox(height: EmberSpace.sm),
        (_) => Text(
          'Left out: ${candidate.exclusions.isEmpty ? 'nothing' : candidate.exclusions.join(', ')}',
        ),
        (_) => Text(
          'Never imported: tokens, prices, item data, progress, corrections, found-in-raid choices, accepted scans, images, screenshot, overlay, hotkey and game log settings.',
          style: secondary,
        ),
        (_) => SettingsRow.toggle(
          name: 'Replace entries that already exist here',
          explanation: 'Off by default: entries you already have are kept.',
          value: replace,
          enabled: !(busy || candidate.alreadyImported),
          onChanged: (value) => setState(() => replace = value),
        ),
        (_) => Text(
          'When the files hold the same entry twice, the newest one is used.',
          style: EmberType.label.copyWith(color: ember.inkTertiary),
        ),
        (_) => Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('import-details-toggle'),
            onPressed: () => setState(() => detailsExpanded = !detailsExpanded),
            icon: Icon(
              detailsExpanded ? Icons.expand_less : Icons.expand_more,
              size: EmberSize.icon,
            ),
            label: const Text('Details'),
          ),
        ),
        if (detailsExpanded) ...[
          (_) => SelectableText(
            'File fingerprint: ${candidate.digest}',
            style: secondary,
          ),
          for (final row in candidate.accounting)
            (_) => Padding(
              padding: const EdgeInsets.only(top: EmberSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${row.kind} #${row.inputOrder} • ${row.key} • ${row.disposition}',
                    style: secondary,
                  ),
                  Text(
                    row.reason,
                    style: EmberType.label.copyWith(color: ember.inkTertiary),
                  ),
                ],
              ),
            ),
        ],
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows(context);
    return AlertDialog(
      title: const Text('Import saved settings and history'),
      content: SizedBox(
        width: 720,
        height: MediaQuery.sizeOf(context).height * .68,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) => rows[index](context),
              ),
            ),
            if (issue case (:final title, :final hint, :final tone))
              EmberStateBanner(title: title, message: hint, tone: tone),
          ],
        ),
      ),
      actions: _actions(),
    );
  }

  List<Widget> _actions() => [
    if (operation == _ImportOperation.save) const Text('Saving import…'),
    if (operation == _ImportOperation.reload)
      const Text('Reloading imported data…'),
    TextButton(
      onPressed: busy ? null : () => Navigator.pop(context),
      child: const Text('Close'),
    ),
    FilledButton(
      onPressed: busy || preview == null || preview!.alreadyImported
          ? null
          : commit,
      child: const Text('Import now'),
    ),
  ];
}
