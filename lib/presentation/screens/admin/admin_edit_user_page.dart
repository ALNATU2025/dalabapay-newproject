// lib/presentation/screens/admin/admin_edit_user_page.dart
// Edit User: profile fields and account status (PATCH /api/admin/users/:id)
// and PIN unlock / reset. The balance changes only through Credit / Debit
// Wallet, so every change is recorded.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

class AdminEditUserPage extends StatefulWidget {
  final AdminUser user;
  const AdminEditUserPage({super.key, required this.user});

  @override
  State<AdminEditUserPage> createState() => _AdminEditUserPageState();
}

class _AdminEditUserPageState extends State<AdminEditUserPage> {
  late final _name = TextEditingController(text: widget.user.name);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _balance =
      TextEditingController(text: widget.user.balance.toStringAsFixed(2));
  late bool _active = widget.user.active;
  late bool _pinLocked = widget.user.pinLocked;
  late bool _pinSet = widget.user.pinSet;
  DateTime? _lockedUntil;
  // Cable TV commission % for this user (Nigeria). null = the default.
  final _cable = TextEditingController();
  double? _cableRate;
  double _cableDefault = 0.5;
  bool _cableLoaded = false;
  bool _saving = false;
  bool _pinBusy = false;
  // Account level and this user's own limits (blank = the tier's).
  int _tier = 1;
  int _tierLoaded = 0;
  final _tierDaily = TextEditingController();
  final _tierMax = TextEditingController();
  double? _tierDailyWas;
  double? _tierMaxWas;
  bool _limitsLoaded = false;
  double _money = 0;

  bool get _canEdit => adminCan('users:write');

  /// Delete this customer's account (e.g. they asked us to). Their details
  /// are removed; transaction records stay as the law requires.
  Future<void> _deleteAccount() async {
    final u = widget.user;
    final reason = TextEditingController();
    final name = TextEditingController();
    var force = false;
    final ok = await showAdminSheet<bool>(
      context,
      title: 'Delete account',
      builder: (ctx, setSheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DPBanner(
            'This permanently removes ${u.name}\'s name, email, phone, photo, PIN and devices, and signs them out everywhere. '
            'Their transaction history is kept (as "Deleted user") because the law requires it. This can\'t be undone.',
            tone: DPTone.error,
          ),
          const SizedBox(height: 14),
          const DPLabel('Reason'),
          DPField(controller: reason, hint: 'e.g. Customer asked by email on 29 Nov', maxLines: 2),
          const SizedBox(height: 10),
          DPLabel('Type "${u.name}" to confirm'),
          DPField(controller: name, hint: u.name),
          if (_money > 0) ...[
            const SizedBox(height: 10),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: force,
              onChanged: (v) => setSheet(() => force = v ?? false),
              title: Text('Delete even though money is still in this account', style: DP.bodyStrong),
              subtitle: Text('Pay the customer out first if you can.', style: DP.caption),
            ),
          ],
          const SizedBox(height: 14),
          DPButton(
            label: 'Delete account permanently',
            background: DP.red,
            onPressed: () async {
              if (reason.text.trim().length < 3) {
                dpSnack(ctx, 'Give a reason', error: true);
                return;
              }
              if (name.text.trim().toLowerCase() != u.name.trim().toLowerCase()) {
                dpSnack(ctx, 'Type the full name exactly', error: true);
                return;
              }
              try {
                await api.delete('/api/admin/users/${u.id}', {
                  'reason': reason.text.trim(),
                  'confirmName': name.text.trim(),
                  if (force) 'force': true,
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              } catch (e) {
                if (ctx.mounted) dpSnack(ctx, errorMessage(e), error: true);
              }
            },
          ),
        ],
      ),
    );
    reason.dispose();
    name.dispose();
    if (ok == true && mounted) {
      dpSnack(context, 'Account deleted', success: true);
      Navigator.of(context).pop(true);
    }
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final j = asMap(await api.get('/api/admin/users/${widget.user.id}'));
      if (!mounted) return;
      setState(() {
        _pinLocked = j['pinLocked'] == true;
        _pinSet = j['pinSet'] == true;
        _lockedUntil = j['pinLockedUntil'] == null ? null : parseDate(j['pinLockedUntil']);
        _balance.text = toDouble(j['balance']).toStringAsFixed(2);
        _money = toDouble(j['balance']) + toDouble(j['commissionBalance']);
        _cableRate = j['cableCommission'] == null ? null : toDouble(j['cableCommission']);
        if (j['cableCommissionDefault'] != null) _cableDefault = toDouble(j['cableCommissionDefault']);
        _cable.text = _cableRate == null ? '' : _pct(_cableRate!);
        _cableLoaded = true;
        _tier = toInt(j['tier']) == 0 ? 1 : toInt(j['tier']);
        _tierLoaded = _tier;
        _tierDailyWas = j['tierDaily'] == null ? null : toDouble(j['tierDaily']);
        _tierMaxWas = j['tierMaxBalance'] == null ? null : toDouble(j['tierMaxBalance']);
        _tierDaily.text = _tierDailyWas == null ? '' : _pct(_tierDailyWas!);
        _tierMax.text = _tierMaxWas == null ? '' : _pct(_tierMaxWas!);
        _limitsLoaded = true;
      });
    } catch (_) {}
  }

  Future<void> _pinAction(String action, String done) async {
    setState(() => _pinBusy = true);
    try {
      final j = asMap(await api.post('/api/admin/users/${widget.user.id}/pin/$action'));
      if (!mounted) return;
      setState(() {
        _pinBusy = false;
        _pinLocked = j['pinLocked'] == true;
        _pinSet = j['pinSet'] == true;
        _lockedUntil = null;
      });
      dpSnack(context, done, success: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pinBusy = false);
      dpSnack(context, errorMessage(e), error: true);
    }
  }

  static String _pct(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');

  bool get _nigerian => widget.user.country != 'SL';

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _balance, _cable, _tierDaily, _tierMax]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || !_email.text.contains('@')) {
      dpSnack(context, 'Enter a full name and a valid email address',
          error: true);
      return;
    }
    final u = widget.user;
    final cableText = _cable.text.trim();
    final double? cable = cableText.isEmpty ? null : double.tryParse(cableText);
    if (cableText.isNotEmpty && (cable == null || cable < 0 || cable > 10)) {
      dpSnack(context, 'Cable TV commission must be between 0% and 10%', error: true);
      return;
    }
    double? limit(TextEditingController c) => c.text.trim().isEmpty ? null : double.tryParse(c.text.replaceAll(',', '').trim());
    final tierDaily = limit(_tierDaily);
    final tierMax = limit(_tierMax);
    if ((_tierDaily.text.trim().isNotEmpty && tierDaily == null) || (_tierMax.text.trim().isNotEmpty && tierMax == null)) {
      dpSnack(context, 'Enter the limits as numbers, or leave them blank', error: true);
      return;
    }
    final body = <String, dynamic>{
      if (_nigerian && _cableLoaded && cable != _cableRate) 'cableCommission': cable,
      if (_tierLoaded > 0 && _tier != _tierLoaded) 'tier': _tier,
      if (_limitsLoaded && tierDaily != _tierDailyWas) 'tierDaily': tierDaily,
      if (_limitsLoaded && tierMax != _tierMaxWas) 'tierMaxBalance': tierMax,
      if (_name.text.trim() != u.name) 'fullName': _name.text.trim(),
      if (_email.text.trim().toLowerCase() != u.email) 'email': _email.text.trim().toLowerCase(),
      if (_phone.text.trim() != u.phone) 'phone': _phone.text.trim(),
      if (_active != u.active) 'isActive': _active,
    };
    if (body.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    try {
      await api.patch('/api/admin/users/${u.id}', body);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      dpSnack(context, errorMessage(e), error: true);
      return;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    dpSnack(context, 'User updated', success: true);
    Navigator.pop(context, true);
  }

  Widget _switch(String title, String sub, bool v, ValueChanged<bool> on,
      IconData icon) {
    return DPMenuRow(
      icon: icon,
      title: title,
      subtitle: sub,
      trailing: Switch(value: v, onChanged: on),
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return AdminScaffold(
      title: 'Edit User Profile',
      breadcrumb: 'Admin / Users / Edit',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          DPBanner(
            _canEdit
                ? 'You can edit this user\'s details. Every change is logged.'
                : 'View only — your role can\'t edit users.',
            tone: DPTone.info,
            icon: Icons.admin_panel_settings_outlined,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              DPAvatar(name: u.name, size: 56),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.name, style: DP.bodyStrong),
                    Text('${roleLabel(u.role)} · Joined ${dateLabel(u.joined)}',
                        style: DP.caption),
                    Text(
                      u.online
                          ? 'Online now'
                          : 'Last seen ${u.lastSeen == null ? 'never' : timeAgo(u.lastSeen!).toLowerCase()} · Last sign-in ${u.lastLogin == null ? 'never' : timeAgo(u.lastLogin!).toLowerCase()}',
                      style: DP.caption.copyWith(color: u.online ? DP.green : DP.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const DPSectionHeader('User Information'),
          const DPLabel('Full Name'),
          DPField(
            controller: _name,
            hint: 'Full name',
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 14),
          const DPLabel('Email Address'),
          DPField(
            controller: _email,
            hint: 'Email',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 14),
          const DPLabel('Phone Number'),
          DPField(
            controller: _phone,
            hint: 'Phone',
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
          ),
          const SizedBox(height: 14),
          const DPLabel('Wallet Balance (₦)'),
          DPField(
            controller: _balance,
            hint: 'Wallet balance',
            prefixText: '₦  ',
            readOnly: true,
          ),
          const DPHelper('Use Credit / Debit Wallet on the user to change the balance.'),
          if (_nigerian) ...[
            const SizedBox(height: 22),
            const DPSectionHeader('Cable TV Commission'),
            DPCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFFA855F7)]),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.live_tv_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Earns on DStv, GOtv & StarTimes', style: DP.bodyStrong),
                            Text(
                              _cableRate == null
                                  ? 'Using the default: ${_pct(_cableDefault)}%'
                                  : 'Custom rate: ${_pct(_cableRate!)}% (default ${_pct(_cableDefault)}%)',
                              style: DP.caption,
                            ),
                          ],
                        ),
                      ),
                      StatusPill(_cableRate == null ? 'DEFAULT' : 'CUSTOM',
                          color: _cableRate == null ? DP.muted : DP.green),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DPField(
                    controller: _cable,
                    hint: 'Default (${_pct(_cableDefault)}%)',
                    enabled: _canEdit && _cableLoaded,
                    onChanged: (_) => setState(() {}),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}(\.\d{0,2})?')),
                    ],
                    suffix: const Padding(
                      padding: EdgeInsets.only(right: 14),
                      child: Text('%', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const DPHelper('Commission paid to this user on every Cable TV payment. Leave empty to use the default.'),
                  if (_canEdit && _cable.text.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _cable.clear()),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: Text('Use default (${_pct(_cableDefault)}%)'),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          const DPSectionHeader('Account Controls'),
          DPCard(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              children: [
                _switch(
                  'Account Status',
                  _active
                      ? 'User can access the system'
                      : 'User account is disabled',
                  _active,
                  (v) {
                    if (_canEdit) setState(() => _active = v);
                  },
                  DPIcons.user,
                ),
                Divider(height: 1, color: DP.borderSoft),
                DPMenuRow(
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Role',
                  subtitle: 'Change roles in Admin Control (Super Admin)',
                  trailing: StatusPill(roleLabel(u.role)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const DPSectionHeader('Account Level & Limits'),
          DPCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tier', style: DP.caption),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final t in [1, 2, 3, 4])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('Tier $t'),
                          selected: _tier == t,
                          onSelected: _canEdit ? (_) => setState(() => _tier = t) : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Limits for this user only (${_nigerian ? '₦' : 'Le'}). Leave blank to use the tier\'s limits.',
                  style: DP.caption,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Daily limit', style: DP.caption),
                          const SizedBox(height: 4),
                          DPField(
                            controller: _tierDaily,
                            hint: 'Tier default',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            enabled: _canEdit && _limitsLoaded,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Max balance', style: DP.caption),
                          const SizedBox(height: 4),
                          DPField(
                            controller: _tierMax,
                            hint: 'Tier default',
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            enabled: _canEdit && _limitsLoaded,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const DPSectionHeader('PIN Management'),
          DPCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Text('Lock Status', style: DP.body),
                    const Spacer(),
                    StatusPill(
                        _pinLocked ? 'LOCKED' : (_pinSet ? 'UNLOCKED' : 'NOT SET'),
                        color: _pinLocked ? DP.red : (_pinSet ? DP.green : DP.amber)),
                  ],
                ),
                if (_pinLocked && _lockedUntil != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text('Lock Remaining', style: DP.caption),
                      const Spacer(),
                      Text(
                        '${_lockedUntil!.difference(DateTime.now()).inMinutes.clamp(0, 9999)} min',
                        style: DP.bodyStrong,
                      ),
                    ],
                  ),
                ],
                if (_pinBusy) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(color: DP.green),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DPOutlineButton(
                        label: 'Unlock PIN',
                        icon: Icons.lock_open_rounded,
                        height: 46,
                        onPressed: _pinLocked && !_pinBusy && adminCan('users:pin')
                            ? () => _pinAction('unlock', 'PIN unlocked')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DPOutlineButton(
                        label: 'Reset PIN',
                        icon: DPIcons.refresh,
                        color: DP.amber,
                        height: 46,
                        onPressed: !_pinSet || _pinBusy || !adminCan('users:pin')
                            ? null
                            : () async {
                          final ok = await dpDialog(
                            context,
                            title: 'Reset PIN?',
                            message:
                                'This removes ${u.name}\'s payment PIN. They\'ll create a new one before their next payment.',
                            confirmLabel: 'Reset',
                            cancelLabel: 'Cancel',
                            tone: DPTone.warning,
                          );
                          if (ok == true && mounted) {
                            _pinAction('reset', 'PIN reset — the user will create a new one');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (adminCan('users:delete') && widget.user.role == 'user') ...[
            const SizedBox(height: 22),
            const DPSectionHeader('Danger zone'),
            DPCard(
              padding: const EdgeInsets.all(16),
              borderColor: DP.red.withValues(alpha: 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delete this account', style: DP.bodyStrong),
                  const SizedBox(height: 4),
                  Text('For example when the customer asks for their account to be deleted.', style: DP.caption),
                  const SizedBox(height: 12),
                  DPOutlineButton(label: 'Delete account', icon: Icons.delete_forever_rounded, color: DP.red, onPressed: _deleteAccount),
                ],
              ),
            ),
          ],
        ],
      ),
      bottom: DPBottomAction(
        child: DPButton(
          label: _saving ? 'Saving...' : 'Save Changes',
          loading: _saving,
          onPressed: _canEdit && !_saving ? _save : null,
        ),
      ),
    );
  }
}
