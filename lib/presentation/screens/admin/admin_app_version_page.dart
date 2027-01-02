// lib/presentation/screens/admin/admin_app_version_page.dart
// Admin → App version: force people on old versions to update.
//   GET /api/admin/settings  → app {minVersion, blockOldApps, message, androidUrl}
//   PUT /api/admin/settings  {app: {...}}
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../core/app_update.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

class AdminAppVersionPage extends StatefulWidget {
  const AdminAppVersionPage({super.key});

  @override
  State<AdminAppVersionPage> createState() => _AdminAppVersionPageState();
}

class _AdminAppVersionPageState extends State<AdminAppVersionPage> {
  final _min = TextEditingController();
  final _message = TextEditingController();
  final _url = TextEditingController();
  bool _blockOld = false;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _min.dispose();
    _message.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final s = asMap(await api.get('/api/admin/settings'));
    final a = asMap(s['app']);
    if (!_loaded) {
      _min.text = str(a['minVersion']);
      _message.text = str(a['message']);
      _url.text = str(a['androidUrl']).isEmpty ? AppUpdate.defaultStoreUrl : str(a['androidUrl']);
      _blockOld = a['blockOldApps'] == true;
      _loaded = true;
    }
    return a;
  }

  Future<void> _save() async {
    final min = _min.text.trim();
    if (min.isNotEmpty && !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(min)) {
      dpSnack(context, 'Use a version like 1.5.1', error: true);
      return;
    }
    if (min.isNotEmpty && !kIsWeb && AppUpdate.compare(AppUpdate.version, min) < 0) {
      // Your own phone would be locked out too: make sure that's intended.
      final go = await dpDialog(context,
          title: 'Your app is older too',
          message: 'This phone has ${AppUpdate.version}. After saving, it will ask you to update as well. Continue?',
          confirmLabel: 'Save',
          cancelLabel: 'Cancel',
          tone: DPTone.warning);
      if (go != true) return;
    }
    setState(() => _saving = true);
    await runWithFeedback(
      context,
      () => api.patch('/api/admin/settings', {
        'app': {
          'minVersion': min,
          'blockOldApps': _blockOld,
          if (_message.text.trim().length >= 5) 'message': _message.text.trim(),
          if (_url.text.trim().isNotEmpty) 'androidUrl': _url.text.trim(),
        },
      }),
      success: 'Saved',
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = adminCan('settings:write');
    return AdminScaffold(
      title: 'App version',
      breadcrumb: 'Admin / App version',
      body: AsyncView<Map<String, dynamic>>(
        load: _load,
        builder: (context, _, __) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            DPBanner(
              'Only raise the minimum after the new version is live on the Play Store for everyone, or people will be asked to update before they can. This phone: ${AppUpdate.version}.',
              tone: DPTone.warning,
              icon: DPIcons.info,
            ),
            const SizedBox(height: 18),
            const DPLabel('Minimum version'),
            DPField(key: const ValueKey('min-version'), controller: _min, hint: 'e.g. 1.5.1 (empty = no forced update)', enabled: canEdit),
            const DPHelper('Apps older than this must update before they can be used. The website is never blocked.'),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _blockOld,
              onChanged: canEdit ? (v) => setState(() => _blockOld = v) : null,
              title: Text('Also ask very old apps (1.5.0 and earlier) to update', style: DP.bodyStrong),
              subtitle: Text(
                'Those versions can\'t show the update screen: they show the message below as an error when they try to load anything.',
                style: DP.caption,
              ),
            ),
            const SizedBox(height: 8),
            const DPLabel('Message'),
            DPField(controller: _message, hint: 'A new version of Dalabapay is available. Please update to continue.', maxLines: 3, maxLength: 200, enabled: canEdit),
            const DPLabel('Play Store link'),
            DPField(controller: _url, hint: AppUpdate.defaultStoreUrl, enabled: canEdit),
            const SizedBox(height: 20),
            if (canEdit) DPButton(label: 'Save', loading: _saving, onPressed: _saving ? null : _save),
          ],
        ),
      ),
    );
  }
}
