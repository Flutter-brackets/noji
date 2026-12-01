import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:noji/core/constants/app_constants.dart';
import 'package:noji/features/webview/data/webview_diagnostics.dart';

class DiagnosticsDialog extends StatefulWidget {
  const DiagnosticsDialog({super.key});

  static Future<void> show(BuildContext context) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const DiagnosticsDialog(),
  );

  @override
  State<DiagnosticsDialog> createState() => _DiagnosticsDialogState();
}

class _DiagnosticsDialogState extends State<DiagnosticsDialog> {
  String _userAgent = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadUa();
  }

  Future<void> _loadUa() async {
    final String ua = await WebviewDiagnostics.readUserAgent();
    if (mounted) setState(() => _userAgent = ua);
  }

  Future<void> _copyLog() async {
    await Clipboard.setData(
      ClipboardData(text: WebviewDiagnostics.buildReport(_userAgent)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Diagnostics log copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<String> events = WebviewDiagnostics.events;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AlertDialog(
        title: const Text('Noji Diagnostics'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Version: ${AppConstants.appVersion} (${AppConstants.buildNumber})'),
              const SizedBox(height: 6),
              SelectableText('UA: $_userAgent', style: const TextStyle(fontSize: 12)),
              const Divider(),
              Text('Events (${events.length}/${WebviewDiagnostics.maxEvents}):'),
              const SizedBox(height: 4),
              Expanded(
                child: ListView.builder(
                  itemCount: events.length,
                  itemBuilder: (_, int i) => Text(
                    events[i],
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(onPressed: _loadUa, child: const Text('Refresh UA')),
          TextButton(onPressed: _copyLog, child: const Text('Copy log')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
