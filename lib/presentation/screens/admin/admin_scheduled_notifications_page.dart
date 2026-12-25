// lib/presentation/screens/admin/admin_scheduled_notifications_page.dart
// Scheduled notifications: write a message once and it is sent to users
// automatically at its time — every day, on chosen days, or once — without
// an admin pressing send.
//   GET/POST /api/admin/schedules · PATCH/DELETE /api/admin/schedules/:id
//   POST /api/admin/schedules/:id/send-now
import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import 'admin_widgets.dart';

const _audiences = {'all': 'Everyone', 'ng': 'Nigeria', 'sl': 'Sierra Leone', 'agents': 'Agents'};
const _zones = {'Africa/Lagos': 'Nigeria time (WAT)', 'Africa/Freetown': 'Sierra Leone time (GMT)'};
const _types = {'announcement': 'Announcement', 'promotional': 'Promotion', 'alert': 'Alert'};
const _dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

class AdminScheduledNotificationsPage extends StatefulWidget {
  const AdminScheduledNotificationsPage({super.key});

  @override
  State<AdminScheduledNotificationsPage> createState() => _AdminScheduledNotificationsPageState();
}

class _AdminScheduledNotificationsPageState extends State<AdminScheduledNotificationsPage> {
  Key _key = UniqueKey();
  void _reload() => setState(() => _key = UniqueKey());

  Future<Map<String, dynamic>> _load() async => asMap(await api.get('/api/admin/schedules'));

  static String repeatLabel(Map<String, dynamic> s) {
    final time = str(s['time']);
    return switch (str(s['repeat'])) {
      'weekdays' => 'Mon–Fri at $time',
      'days' => '${asList(s['days']).map((d) => _dayNames[toInt(d)]).join(', ')} at $time',
      'once' => 'Once on ${str(s['date'])} at $time',
      _ => 'Every day at $time',
    };
  }

  Future<void> _edit([Map<String, dynamic>? s]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => _ScheduleEditor(existing: s)),
    );
    if (saved == true) _reload();
  }

  Future<void> _toggle(Map<String, dynamic> s, bool on) async {
    final r = await runWithFeedback(context, () => api.patch('/api/admin/schedules/${s['id']}', {'active': on}),
        success: on ? 'Scheduled notification turned on' : 'Paused');
    if (r != null) _reload();
  }

  Future<void> _sendNow(Map<String, dynamic> s) async {
    final r = await runWithFeedback(context, () => api.post('/api/admin/schedules/${s['id']}/send-now'));
    if (r != null && mounted) dpSnack(context, 'Sent to ${toInt(asMap(r)['sent'])} users', success: true);
  }

  Future<void> _delete(Map<String, dynamic> s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete scheduled notification?'),
        content: Text('"${str(s['title'])}" will stop being sent.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Delete', style: TextStyle(color: DP.red))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final r = await runWithFeedback(context, () => api.delete('/api/admin/schedules/${s['id']}'), success: 'Deleted');
    if (r != null) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: 'Scheduled Notifications',
      breadcrumb: 'Admin / Notifications / Scheduled',
      body: AsyncView<Map<String, dynamic>>(
        key: _key,
        load: _load,
        builder: (context, d, reload) {
          final items = asList(d['items']).map(asMap).toList();
          return RefreshIndicator(
            color: DP.green,
            onRefresh: reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              children: [
                const DPBanner(
                  'Write a message once and it goes out automatically at its time — every day, on chosen days, or once. '
                  'Users get it as a push notification and in their notifications list.',
                  tone: DPTone.info,
                ),
                const SizedBox(height: 14),
                DPButton(label: 'New scheduled notification', icon: Icons.add_alarm_rounded, onPressed: () => _edit()),
                const SizedBox(height: 18),
                if (items.isEmpty)
                  const DPEmptyState(
                    icon: Icons.schedule_send_rounded,
                    title: 'Nothing scheduled yet',
                    message: 'Example: "Good morning ☀️ — buy data before work" every day at 7:30.',
                  ),
                for (final s in items) ...[
                  DPBrandPanel(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          DPIconBadge.blue(s['active'] == true ? Icons.schedule_send_rounded : Icons.pause_circle_outline_rounded, size: 36, iconSize: 19),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(str(s['title']), style: DP.bodyStrong, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text('${repeatLabel(s)} · ${_audiences[str(s['audience'])] ?? 'Everyone'}', style: DP.caption),
                            ]),
                          ),
                          Switch(value: s['active'] == true, activeColor: DP.green, onChanged: (v) => _toggle(s, v)),
                        ]),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(str(s['message']), style: DP.body.copyWith(color: DP.inkSoft)),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          [
                            if (s['active'] == true && s['nextRunAt'] != null) 'Next: ${AdminTime.label(str(s['nextRunAt']))}',
                            if (s['lastSentAt'] != null) 'Last sent ${AdminTime.label(str(s['lastSentAt']))} to ${toInt(s['lastRecipients'])}',
                            if (toInt(s['sentCount']) > 0) 'Sent ${toInt(s['sentCount'])}×',
                            _zones[str(s['timezone'])] ?? '',
                          ].where((e) => e.isNotEmpty).join(' · '),
                          style: DP.caption,
                        ),
                        Row(children: [
                          TextButton.icon(onPressed: () => _edit(s), icon: const Icon(Icons.edit_rounded, size: 18), label: const Text('Edit')),
                          TextButton.icon(onPressed: () => _sendNow(s), icon: const Icon(Icons.send_rounded, size: 18), label: const Text('Send now')),
                          const Spacer(),
                          IconButton(tooltip: 'Delete', onPressed: () => _delete(s), icon: Icon(Icons.delete_outline_rounded, color: DP.red)),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Simple local-time labels for the list.
class AdminTime {
  static String label(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '${d.day} ${m[d.month - 1]}, $hh:$mm';
  }
}

class _ScheduleEditor extends StatefulWidget {
  final Map<String, dynamic>? existing;
  const _ScheduleEditor({this.existing});

  @override
  State<_ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<_ScheduleEditor> {
  late final _title = TextEditingController(text: str(widget.existing?['title']));
  late final _message = TextEditingController(text: str(widget.existing?['message']));
  late String _audience = str(widget.existing?['audience'], 'all');
  late String _type = str(widget.existing?['type'], 'announcement');
  late String _zone = str(widget.existing?['timezone'], 'Africa/Lagos');
  late String _repeat = str(widget.existing?['repeat'], 'daily');
  late Set<int> _days = asList(widget.existing?['days']).map((e) => toInt(e)).toSet();
  late String? _date = widget.existing?['date'] as String?;
  late bool _email = widget.existing?['email'] == true;
  late TimeOfDay _time = () {
    final t = str(widget.existing?['time'], '08:00').split(':');
    return TimeOfDay(hour: int.tryParse(t[0]) ?? 8, minute: int.tryParse(t.length > 1 ? t[1] : '0') ?? 0);
  }();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _message.dispose();
    super.dispose();
  }

  String get _hhmm => '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _save() async {
    if (_title.text.trim().length < 2 || _message.text.trim().length < 2) {
      dpSnack(context, 'Write a title and a message', error: true);
      return;
    }
    if (_repeat == 'days' && _days.isEmpty) {
      dpSnack(context, 'Pick at least one day', error: true);
      return;
    }
    if (_repeat == 'once' && _date == null) {
      dpSnack(context, 'Pick the date', error: true);
      return;
    }
    final body = {
      'title': _title.text.trim(),
      'message': _message.text.trim(),
      'type': _type,
      'audience': _audience,
      'email': _email,
      'time': _hhmm,
      'timezone': _zone,
      'repeat': _repeat,
      if (_repeat == 'days') 'days': (_days.toList()..sort()),
      if (_repeat == 'once') 'date': _date,
      'active': widget.existing?['active'] ?? true,
    };
    setState(() => _saving = true);
    try {
      if (widget.existing == null) {
        await api.post('/api/admin/schedules', body);
      } else {
        await api.patch('/api/admin/schedules/${widget.existing!['id']}', body);
      }
      if (!mounted) return;
      dpSnack(context, 'Saved — it will be sent automatically', success: true);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _chips(Map<String, String> options, String value, ValueChanged<String> on) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in options.entries)
            ChoiceChip(label: Text(e.value), selected: value == e.key, onSelected: (_) => setState(() => on(e.key))),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return AdminScaffold(
      title: widget.existing == null ? 'New Scheduled Notification' : 'Edit Scheduled Notification',
      breadcrumb: 'Admin / Notifications / Scheduled',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: [
          const DPLabel('Title'),
          DPField(controller: _title, hint: 'e.g. Good morning ☀️', maxLength: 60),
          const SizedBox(height: 10),
          const DPLabel('Message'),
          DPField(controller: _message, hint: 'e.g. Buy data before work — instant, and you earn commission.', maxLines: 4, maxLength: 240),
          NameTagHelper(title: _title, message: _message),
          const DPLabel('Send to'),
          _chips(_audiences, _audience, (v) => _audience = v),
          const SizedBox(height: 14),
          const DPLabel('Type'),
          _chips(_types, _type, (v) => _type = v),
          const SizedBox(height: 14),
          const DPLabel('When'),
          _chips(const {'daily': 'Every day', 'weekdays': 'Mon–Fri', 'days': 'Pick days', 'once': 'Once'}, _repeat, (v) => _repeat = v),
          if (_repeat == 'days') ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, children: [
              for (var i = 0; i < 7; i++)
                FilterChip(
                  label: Text(_dayNames[i]),
                  selected: _days.contains(i),
                  onSelected: (v) => setState(() => v ? _days.add(i) : _days.remove(i)),
                ),
            ]),
          ],
          if (_repeat == 'once') ...[
            const SizedBox(height: 10),
            DPOutlineButton(
              label: _date == null ? 'Pick the date' : 'Date: $_date',
              icon: Icons.event_rounded,
              onPressed: () async {
                final now = DateTime.now();
                final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: now);
                if (d != null) setState(() => _date = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
              },
            ),
          ],
          const SizedBox(height: 10),
          DPOutlineButton(
            label: 'Time: $_hhmm',
            icon: Icons.schedule_rounded,
            onPressed: () async {
              final t = await showTimePicker(context: context, initialTime: _time);
              if (t != null) setState(() => _time = t);
            },
          ),
          const SizedBox(height: 10),
          _chips(_zones, _zone, (v) => _zone = v),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _email,
            activeColor: DP.green,
            onChanged: (v) => setState(() => _email = v),
            title: Text('Also email it', style: DP.bodyStrong),
            subtitle: Text('Users with an email address get it by email too', style: DP.caption),
          ),
          const SizedBox(height: 10),
          DPButton(label: 'Save', loading: _saving, onPressed: _saving ? null : _save),
        ],
      ),
    );
  }
}
