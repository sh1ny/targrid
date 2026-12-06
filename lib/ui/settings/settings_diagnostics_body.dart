import 'package:material_ui/material_ui.dart';

/// The body of the Diagnostics section: Map inputs, Scans and Data sources,
/// each under a small heading.
///
/// The section's own expansion decides whether this is built at all, so a
/// collapsed Diagnostics does no scan or source work.
class SettingsDiagnosticsBody extends StatelessWidget {
  const SettingsDiagnosticsBody({
    super.key,
    required this.mapInputs,
    required this.scans,
    required this.dataSources,
  });

  final Widget mapInputs;
  final Widget scans;
  final Widget dataSources;

  Widget _heading(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(title, style: Theme.of(context).textTheme.titleSmall),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading(context, 'Map inputs'),
      mapInputs,
      _heading(context, 'Scans'),
      scans,
      _heading(context, 'Data sources'),
      dataSources,
    ],
  );
}
