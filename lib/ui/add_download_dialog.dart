import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/settings_service.dart';
import '../core/utils.dart';
import 'strings_scope.dart';

class AddDownloadResult {
  AddDownloadResult({required this.url, required this.fileName, this.saveDir});
  final String url;
  final String fileName;
  final String? saveDir;
}

Future<AddDownloadResult?> showAddDownloadDialog(BuildContext context) {
  return showDialog<AddDownloadResult>(
    context: context,
    builder: (_) => const _AddDownloadDialog(),
  );
}

class _AddDownloadDialog extends StatefulWidget {
  const _AddDownloadDialog();

  @override
  State<_AddDownloadDialog> createState() => _AddDownloadDialogState();
}

class _AddDownloadDialogState extends State<_AddDownloadDialog> {
  final _urlCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  late String _dir;
  String? _error;
  final bool _busy = false;

  @override
  void initState() {
    super.initState();
    _dir = context.read<SettingsService>().downloadDir;
    _guessFromClipboard();
  }

  Future<void> _guessFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim();
      if (text != null &&
          text.startsWith('http') &&
          _urlCtrl.text.isEmpty) {
        if (mounted) setState(() => _urlCtrl.text = text);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDir() async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select folder',
      initialDirectory: _dir,
    );
    if (picked != null && mounted) {
      setState(() => _dir = picked);
    }
  }

  void _submit() {
    final s = StringsScope.of(context);
    final url = _urlCtrl.text.trim();
    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      setState(() => _error = s.invalidUrl);
      return;
    }
    var name = sanitizeFileName(_nameCtrl.text.trim());
    if (name == 'download' && _nameCtrl.text.trim().isEmpty) name = '';
    Navigator.pop(
      context,
      AddDownloadResult(
        url: url,
        fileName: name,
        saveDir: _dir.isEmpty ? null : _dir,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StringsScope.of(context);
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(s.addDownload),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _urlCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: s.urlLabel,
                hintText: s.urlHint,
                errorText: _error,
                prefixIcon: const Icon(Icons.link_rounded),
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: s.fileNameLabel,
                prefixIcon: const Icon(Icons.text_fields_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _dir,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, color: scheme.outline),
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickDir,
                  icon: const Icon(Icons.folder_open_rounded),
                  label: Text(s.changeFolder),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _submit,
          icon: const Icon(Icons.download_rounded),
          label: Text(s.start),
        ),
      ],
    );
  }
}
