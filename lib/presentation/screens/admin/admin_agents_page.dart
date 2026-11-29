// lib/presentation/screens/admin/admin_agents_page.dart
// Agent programme: review applications, see agents' monthly sales, remove
// agent status, and set the levels / targets / bonuses.
//   GET /api/admin/agents?status= · POST /api/admin/agents/:id/approve|reject|revoke
//   GET|PATCH /api/admin/agents/program
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

class AdminAgentsPage extends StatefulWidget {
  const AdminAgentsPage({super.key});

  @override
  State<AdminAgentsPage> createState() => _AdminAgentsPageState();
}

class _AdminAgentsPageState extends State<AdminAgentsPage> {
  static const _tabs = ['pending', 'active', 'rejected', 'settings'];
  int _tab = 0;
  Key _key = UniqueKey();

  // Programme settings.
  bool _enabled = true;
  bool _auto = false;
  int _minTier = 2;
  final Map<String, List<_LevelRow>> _levels = {'ngLevels': [], 'slLevels': []};
  bool _saving = false;

  void _reload() => setState(() => _key = UniqueKey());

  Future<Map<String, dynamic>> _load() async {
    if (_tabs[_tab] == 'settings') {
      final p = asMap(await api.get('/api/admin/agents/program'));
      _enabled = p['enabled'] != false;
      _auto = p['autoApprove'] == true;
      _minTier = toInt(p['minTier']) == 0 ? 1 : toInt(p['minTier']);
      for (final k in _levels.keys) {
        for (final r in _levels[k]!) {
          r.dispose();
        }
        _levels[k] = asList(p[k]).map((l) => _LevelRow.from(asMap(l))).toList();
      }
      return p;
    }
    return asMap(await api.get('/api/admin/agents', query: {'status': _tabs[_tab]}));
  }

  @override
  void dispose() {
    for (final l in _levels.values) {
      for (final r in l) {
        r.dispose();
      }
    }
    super.dispose();
  }

  Future<String?> _askReason(String title, String button) async {
    final c = TextEditingController();
    return showAdminSheet<String>(
      context,
      title: title,
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DPLabel('Reason (the customer sees this)'),
          DPField(controller: c, hint: 'e.g. Sales activity doesn\'t match an agent', maxLines: 3),
          const SizedBox(height: 16),
          DPButton(
            label: button,
            background: DP.red,
            onPressed: () {
              if (c.text.trim().length < 3) {
                dpSnack(ctx, 'Give a reason', error: true);
                return;
              }
              Navigator.pop(ctx, c.text.trim());
            },
          ),
        ],
      ),
    );
  }

  Future<void> _act(Map<String, dynamic> item, String action) async {
    final u = asMap(item['user']);
    String? reason;
    if (action != 'approve') {
      reason = await _askReason(action == 'reject' ? 'Reject ${str(u['fullName'])}' : 'Remove agent status', action == 'reject' ? 'Reject' : 'Remove');
      if (reason == null) return;
    }
    if (!mounted) return;
    final r = await runWithFeedback(
      context,
      () => api.post('/api/admin/agents/${u['id']}/$action', {if (reason != null) 'reason': reason}),
      success: switch (action) { 'approve' => 'Agent approved', 'reject' => 'Application rejected', _ => 'Agent status removed' },
    );
    if (r != null && mounted) _reload();
  }

  Future<void> _save() async {
    final body = <String, dynamic>{'enabled': _enabled, 'autoApprove': _auto, 'minTier': _minTier};
    for (final k in _levels.keys) {
      final rows = _levels[k]!;
      final list = <Map<String, dynamic>>[];
      for (final r in rows) {
        final m = r.toJson();
        if (m == null) {
          dpSnack(context, 'Fill every level with a name and numbers', error: true);
          return;
        }
        list.add(m);
      }
      if (!list.any((l) => l['monthlyVolume'] == 0)) {
        dpSnack(context, 'One level must start at 0 sales', error: true);
        return;
      }
      body[k] = list;
    }
    setState(() => _saving = true);
    try {
      await api.patch('/api/admin/agents/program', body);
      if (mounted) dpSnack(context, 'Agent programme saved', success: true);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Agents',
      breadcrumb: 'Admin / Agents',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
            child: DPSegmented(
              options: const ['Pending', 'Agents', 'Rejected', 'Levels'],
              index: _tab,
              onChanged: (i) => setState(() {
                _tab = i;
                _key = UniqueKey();
              }),
            ),
          ),
          Expanded(
            child: AsyncView<Map<String, dynamic>>(
              key: _key,
              load: _load,
              builder: (context, d, reload) => _tabs[_tab] == 'settings' ? _settings() : _list(d),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(Map<String, dynamic> d) {
    final items = asList(d['items']).map(asMap).toList();
    final status = _tabs[_tab];
    if (items.isEmpty) {
      return DPEmptyState(
        icon: Icons.storefront_rounded,
        title: status == 'pending' ? 'No applications waiting' : (status == 'active' ? 'No agents yet' : 'Nothing here'),
        message: status == 'pending' ? 'New agent applications show up here.' : null,
      );
    }
    final canDecide = adminCan('users:approve');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final it = items[i];
        final u = asMap(it['user']);
        final cur = str(it['currency'], 'NGN');
        return DPBrandPanel(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                DPAvatar(name: str(u['fullName']), size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(u['fullName']), style: DP.bodyStrong),
                    Text('${str(u['phone'])} · ${str(u['email'])}', style: DP.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                Text('Tier ${toInt(u['tier'])}', style: DP.caption.copyWith(fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 10),
              Text(str(it['businessName']), style: DP.bodyStrong),
              Text(str(it['address']), style: DP.caption),
              if (status == 'active') ...[
                const SizedBox(height: 8),
                Text(
                  '${str(it['level'], '—')} · sales this month ${DP.moneyIn(toDouble(it['volume']), cur, decimals: false)} · earned ${DP.moneyIn(toDouble(it['earned']), cur, decimals: false)}',
                  style: DP.caption.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
              if (status == 'rejected' && str(it['rejectionReason']).isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('Reason: ${str(it['rejectionReason'])}', style: DP.caption),
              ],
              if (canDecide) ...[
                const SizedBox(height: 12),
                Row(children: [
                  if (status != 'active')
                    Expanded(child: DPButton(label: 'Approve', height: 42, onPressed: () => _act(it, 'approve'))),
                  if (status == 'pending') const SizedBox(width: 10),
                  if (status == 'pending')
                    Expanded(child: DPOutlineButton(label: 'Reject', color: DP.red, onPressed: () => _act(it, 'reject'))),
                  if (status == 'active')
                    Expanded(child: DPOutlineButton(label: 'Remove agent status', color: DP.red, onPressed: () => _act(it, 'revoke'))),
                ]),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _settings() {
    final canEdit = adminCan('settings:write');
    Widget levels(String key, String title, String sym) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DPSectionHeader(title),
            for (var i = 0; i < _levels[key]!.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DPBrandPanel(
                  padding: const EdgeInsets.all(12),
                  child: Column(children: [
                    Row(children: [
                      Expanded(flex: 3, child: _f('Level name', _levels[key]![i].name, canEdit)),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: _f('Extra %', _levels[key]![i].extra, canEdit, number: true)),
                      if (canEdit)
                        IconButton(
                          tooltip: 'Remove level',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: _levels[key]!.length > 1 ? () => setState(() => _levels[key]!.removeAt(i).dispose()) : null,
                        ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(child: _f('Monthly sales target ($sym)', _levels[key]![i].volume, canEdit, number: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _f('Bonus when reached ($sym)', _levels[key]![i].bonus, canEdit, number: true)),
                    ]),
                  ]),
                ),
              ),
            if (canEdit)
              TextButton.icon(
                onPressed: () => setState(() => _levels[key]!.add(_LevelRow.from(const {'name': '', 'monthlyVolume': '', 'extraPercent': '', 'bonus': ''}))),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add level'),
              ),
            const SizedBox(height: 10),
          ],
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const DPBanner(
          'Agents earn the normal commission plus the level\'s extra % on every purchase. The first time each month an agent\'s total purchases reach a level\'s target, the bonus is paid to their earnings automatically. Levels reset on the 1st.',
          tone: DPTone.info,
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _enabled,
          onChanged: canEdit ? (v) => setState(() => _enabled = v) : null,
          title: Text('Programme open', style: DP.bodyStrong),
          subtitle: Text('Off: no new applications and no agent rewards', style: DP.caption),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _auto,
          onChanged: canEdit ? (v) => setState(() => _auto = v) : null,
          title: Text('Approve applications automatically', style: DP.bodyStrong),
        ),
        const SizedBox(height: 6),
        Text('Account level needed to apply', style: DP.caption),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: [
          for (final t in [1, 2, 3, 4])
            ChoiceChip(label: Text('Tier $t'), selected: _minTier == t, onSelected: canEdit ? (_) => setState(() => _minTier = t) : null),
        ]),
        const SizedBox(height: 14),
        levels('ngLevels', 'Nigeria levels', '₦'),
        levels('slLevels', 'Sierra Leone levels', 'Le'),
        DPButton(label: 'Save', loading: _saving, onPressed: canEdit && !_saving ? _save : null),
      ],
    );
  }

  Widget _f(String label, TextEditingController c, bool enabled, {bool number = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: DP.caption),
          const SizedBox(height: 4),
          DPField(
            controller: c,
            enabled: enabled,
            keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            inputFormatters: number ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))] : null,
          ),
        ],
      );
}

class _LevelRow {
  final TextEditingController name;
  final TextEditingController volume;
  final TextEditingController extra;
  final TextEditingController bonus;
  _LevelRow(this.name, this.volume, this.extra, this.bonus);

  static String _n(dynamic v) {
    if (v == null || '$v'.isEmpty) return '';
    final d = toDouble(v);
    return d == d.roundToDouble() ? d.toStringAsFixed(0) : '$d';
  }

  factory _LevelRow.from(Map<String, dynamic> m) => _LevelRow(
        TextEditingController(text: str(m['name'])),
        TextEditingController(text: _n(m['monthlyVolume'])),
        TextEditingController(text: _n(m['extraPercent'])),
        TextEditingController(text: _n(m['bonus'])),
      );

  Map<String, dynamic>? toJson() {
    final v = double.tryParse(volume.text.trim());
    final e = double.tryParse(extra.text.trim());
    final b = double.tryParse(bonus.text.trim().isEmpty ? '0' : bonus.text.trim());
    if (name.text.trim().isEmpty || v == null || e == null || b == null) return null;
    return {'name': name.text.trim(), 'monthlyVolume': v, 'extraPercent': e, 'bonus': b};
  }

  void dispose() {
    name.dispose();
    volume.dispose();
    extra.dispose();
    bonus.dispose();
  }
}
