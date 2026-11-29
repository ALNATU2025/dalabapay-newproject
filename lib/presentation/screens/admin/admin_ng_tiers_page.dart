// lib/presentation/screens/admin/admin_ng_tiers_page.dart
// Nigeria account levels: the daily spending limit and maximum wallet
// balance for each tier (Naira; empty = no limit).
//   GET /api/admin/settings · PATCH /api/admin/settings { ngTiers }
// New accounts start on Tier 1. A single user's tier and own limits are set
// on their page (Users → Edit).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

class AdminNgTiersPage extends StatefulWidget {
  const AdminNgTiersPage({super.key});

  @override
  State<AdminNgTiersPage> createState() => _AdminNgTiersPageState();
}

class _AdminNgTiersPageState extends State<AdminNgTiersPage> {
  static const _tiers = ['1', '2', '3', '4'];
  static const _what = {
    '1': 'New accounts (sign-up)',
    '2': 'ID verified (NIN / BVN)',
    '3': 'Bank account added',
    '4': 'Business',
  };
  final _daily = {for (final t in _tiers) t: TextEditingController()};
  final _max = {for (final t in _tiers) t: TextEditingController()};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [..._daily.values, ..._max.values]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _n(dynamic v) {
    final d = toDouble(v);
    return d == d.roundToDouble() ? d.toStringAsFixed(0) : d.toStringAsFixed(2);
  }

  Future<Map<String, dynamic>> _load() async {
    final s = asMap(await api.get('/api/admin/settings'));
    final t = asMap(s['ngTiers']);
    for (final k in _tiers) {
      final v = asMap(t[k]);
      _daily[k]!.text = v['daily'] == null ? '' : _n(v['daily']);
      _max[k]!.text = v['maxBalance'] == null ? '' : _n(v['maxBalance']);
    }
    return s;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    double? n(TextEditingController c) => c.text.trim().isEmpty ? null : double.tryParse(c.text.trim());
    try {
      await api.patch('/api/admin/settings', {
        'ngTiers': {
          for (final t in _tiers) t: {'daily': n(_daily[t]!), 'maxBalance': n(_max[t]!)},
        },
      });
      if (!mounted) return;
      dpSnack(context, 'Account levels saved', success: true);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _num(String label, TextEditingController c, bool canEdit) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DPLabel(label),
            DPField(
              controller: c,
              hint: 'No limit',
              prefixText: '₦ ',
              enabled: canEdit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final canEdit = adminCan('settings:write');
    return AdminScaffold(
      title: 'Nigeria Account Levels',
      breadcrumb: 'Admin / Account Levels',
      body: AsyncView<Map<String, dynamic>>(
        load: _load,
        builder: (context, _, __) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            const DPBanner(
              'New Nigerian accounts start on Tier 1 and can transact a little until they upgrade. Customers ask for upgrades in the app; approve them in KYC Review. To change one customer\'s tier or give them their own limits, open them in Users → Edit.',
              tone: DPTone.info,
            ),
            const SizedBox(height: 16),
            for (final t in _tiers) ...[
              DPSectionHeader('Tier $t · ${_what[t]}'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _num('Daily limit', _daily[t]!, canEdit)),
                  const SizedBox(width: 10),
                  Expanded(child: _num('Max balance', _max[t]!, canEdit)),
                ],
              ),
            ],
            const SizedBox(height: 8),
            DPButton(label: 'Save', loading: _saving, onPressed: canEdit && !_saving ? _save : null),
          ],
        ),
      ),
    );
  }
}
