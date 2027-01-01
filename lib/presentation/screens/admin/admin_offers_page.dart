// lib/presentation/screens/admin/admin_offers_page.dart
// Admin → Offers (Nigeria): the Home pop-up, the offer line at the top of
// Airtime / Data / Cable TV / Send money / Add money, and the small banners.
//   GET  /api/admin/offers?country=NG
//   PUT  /api/admin/offers
//   POST /api/admin/offers/images   (picture → id)
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';
import '../../widgets/offers.dart';
import 'admin_models.dart';
import 'admin_widgets.dart';

const _screens = {
  'airtime': 'Airtime',
  'data': 'Data',
  'cable': 'Cable TV',
  'send': 'Send money',
  'addMoney': 'Add money',
};

const _routes = {
  '': 'Nothing (just show it)',
  '/airtime': 'Airtime',
  '/data': 'Data',
  '/cabletv': 'Cable TV',
  '/electricity': 'Electricity',
  '/send-money': 'Send money',
  '/wallet': 'Add money',
  '/referral': 'Refer & earn',
  '/international-airtime': 'International airtime',
  '/education': 'Education',
  '/insurance': 'Insurance',
};

const _tones = ['navy', 'green', 'purple', 'orange', 'blue'];
const _icons = ['gift', 'bolt', 'tv', 'phone', 'wifi', 'send', 'wallet', 'star', 'percent', 'party'];

class AdminOffersPage extends StatefulWidget {
  const AdminOffersPage({super.key});

  @override
  State<AdminOffersPage> createState() => _AdminOffersPageState();
}

class _AdminOffersPageState extends State<AdminOffersPage> {
  bool _loaded = false;
  bool _saving = false;
  final Map<String, TextEditingController> _strip = {for (final k in _screens.keys) k: TextEditingController()};
  final Map<String, String> _stripRoute = {for (final k in _screens.keys) k: ''};
  List<Map<String, dynamic>> _banners = [];

  // Pop-up
  bool _popupOn = false;
  String _popupId = '';
  final _pTitle = TextEditingController();
  final _pMessage = TextEditingController();
  final _pButton = TextEditingController();
  String _pRoute = '';
  String _pIcon = 'gift';
  String? _pImage;
  DateTime? _pEnds;

  @override
  void dispose() {
    for (final c in [..._strip.values, _pTitle, _pMessage, _pButton]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async {
    final o = asMap(await api.get('/api/admin/offers', query: {'country': 'NG'}));
    if (!_loaded) {
      final strips = asMap(o['strips']);
      for (final k in _screens.keys) {
        final s = asMap(strips[k]);
        _strip[k]!.text = s['active'] == false ? '' : str(s['text']);
        _stripRoute[k] = _routes.containsKey(str(s['route'])) ? str(s['route']) : '';
      }
      _banners = [for (final b in asList(o['banners'])) asMap(b)];
      final p = asMap(o['popup']);
      _popupOn = p['active'] == true;
      _popupId = str(p['id']);
      _pTitle.text = str(p['title']);
      _pMessage.text = str(p['message']);
      _pButton.text = str(p['buttonLabel']);
      _pRoute = _routes.containsKey(str(p['route'])) ? str(p['route']) : '';
      _pIcon = _icons.contains(str(p['icon'])) ? str(p['icon']) : 'gift';
      _pImage = str(p['imageId']).isEmpty ? null : str(p['imageId']);
      _pEnds = DateTime.tryParse(str(p['endsAt']));
      _loaded = true;
    }
    return o;
  }

  Map<String, dynamic> get _popup => {
        // A new id shows the pop-up again to people who closed the old one.
        'id': _popupId.isEmpty ? 'p${DateTime.now().millisecondsSinceEpoch}' : _popupId,
        'active': _popupOn,
        'title': _pTitle.text.trim(),
        'message': _pMessage.text.trim(),
        'buttonLabel': _pButton.text.trim(),
        'route': _pRoute,
        'icon': _pIcon,
        'imageId': _pImage,
        'endsAt': _pEnds?.toUtc().toIso8601String(),
      };

  Future<void> _save({bool showAgain = false}) async {
    if (_popupOn && _pTitle.text.trim().isEmpty && _pImage == null) {
      dpSnack(context, 'Give the pop-up a title or a picture', error: true);
      return;
    }
    if (showAgain) _popupId = '';
    setState(() => _saving = true);
    final popup = _popup;
    final saved = await runWithFeedback(
      context,
      () => api.put('/api/admin/offers', {
        'country': 'NG',
        'strips': {
          for (final k in _screens.keys)
            k: {'text': _strip[k]!.text.trim(), 'route': _stripRoute[k], 'active': _strip[k]!.text.trim().isNotEmpty},
        },
        'banners': _banners,
        'popup': popup,
      }),
      success: 'Offers saved',
    );
    if (saved != null) {
      _popupId = str(popup['id']);
      Offers.instance.reset();
    }
    if (mounted) setState(() => _saving = false);
  }

  Future<String?> _pickImage() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 80);
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      if (bytes.length > 1000 * 1024) {
        if (mounted) dpSnack(context, 'That picture is too large. Choose one under 1 MB.', error: true);
        return null;
      }
      final name = file.name.toLowerCase();
      final mime = name.endsWith('.png') ? 'image/png' : name.endsWith('.webp') ? 'image/webp' : 'image/jpeg';
      final r = asMap(await api.post('/api/admin/offers/images', {'image': 'data:$mime;base64,${base64Encode(bytes)}'}));
      return str(r['id']);
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
      return null;
    }
  }

  Widget _routePicker(String value, ValueChanged<String> onPick) {
    return DPSelectField(
      value: _routes[value] ?? _routes['']!,
      hint: 'Opens',
      leading: Icon(Icons.open_in_new_rounded, size: 18, color: DP.muted),
      onTap: () async {
        final r = await dpPickFromList<String>(context, title: 'When tapped, open', items: _routes.keys.toList(), labelOf: (k) => _routes[k]!, selected: value);
        if (r != null) onPick(r);
      },
    );
  }

  Widget _iconChips(String value, ValueChanged<String> onPick) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final i in _icons)
        ChoiceChip(
          label: Icon(offerIcon(i), size: 18),
          selected: value == i,
          onSelected: (_) => onPick(i),
        ),
    ]);
  }

  Future<DateTime?> _pickDate(DateTime? current) async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, firstDate: now, lastDate: now.add(const Duration(days: 365)), initialDate: current ?? now.add(const Duration(days: 7)));
    return d == null ? null : DateTime(d.year, d.month, d.day, 23, 59);
  }

  String _date(DateTime? d) => d == null ? 'No end date' : 'Ends ${d.day}/${d.month}/${d.year}';

  // ── Pop-up ────────────────────────────────────────────────

  Widget _popupCard(bool canEdit) {
    return DPCard(
      key: const ValueKey('offers-popup'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _popupOn,
          onChanged: canEdit ? (v) => setState(() => _popupOn = v) : null,
          title: Text('Show the pop-up on Home', style: DP.bodyStrong),
          subtitle: Text('Once a day per customer. No box behind it: just your picture, or an icon and words.', style: DP.caption),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: DPOutlineButton(
              label: _pImage == null ? 'Add a picture' : 'Change picture',
              icon: Icons.image_outlined,
              onPressed: !canEdit
                  ? null
                  : () async {
                      final id = await _pickImage();
                      if (id != null) setState(() => _pImage = id);
                    },
            ),
          ),
          if (_pImage != null) ...[
            const SizedBox(width: 8),
            IconButton(tooltip: 'Remove picture', onPressed: canEdit ? () => setState(() => _pImage = null) : null, icon: const Icon(Icons.delete_outline_rounded, color: DP.red)),
          ],
        ]),
        if (_pImage != null) ...[
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(DP.rLg), child: Image.network(offerImageUrl(_pImage!), height: 140, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          const SizedBox(height: 4),
          Text('With a picture, the picture is the pop-up. Make the words part of the picture.', style: DP.caption),
        ] else ...[
          const SizedBox(height: 12),
          const DPLabel('Icon'),
          _iconChips(_pIcon, (v) => setState(() => _pIcon = v)),
          const SizedBox(height: 12),
          const DPLabel('Title'),
          DPField(controller: _pTitle, hint: 'e.g. No service fee on Cable TV', maxLength: 60, enabled: canEdit),
          const DPLabel('Message'),
          DPField(controller: _pMessage, hint: 'e.g. Renew DStv or GOtv before 31 December.', maxLines: 3, maxLength: 200, enabled: canEdit),
        ],
        const SizedBox(height: 10),
        const DPLabel('Button'),
        DPField(controller: _pButton, hint: 'e.g. Renew now', maxLength: 24, enabled: canEdit),
        const SizedBox(height: 8),
        _routePicker(_pRoute, (r) => setState(() => _pRoute = r)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(_date(_pEnds), style: DP.caption)),
          TextButton(
            onPressed: !canEdit
                ? null
                : () async {
                    final d = await _pickDate(_pEnds);
                    if (d != null) setState(() => _pEnds = d);
                  },
            child: const Text('Set end date'),
          ),
          if (_pEnds != null) TextButton(onPressed: canEdit ? () => setState(() => _pEnds = null) : null, child: const Text('Clear')),
        ]),
        Row(children: [
          Expanded(
            child: DPOutlineButton(
              label: 'Preview',
              icon: Icons.visibility_outlined,
              onPressed: () => showPromoPopup(context, _popup),
            ),
          ),
        ]),
      ]),
    );
  }

  // ── Banners ───────────────────────────────────────────────

  Future<void> _editBanner([int? index]) async {
    final b = index == null
        ? <String, dynamic>{'id': 'b${DateTime.now().millisecondsSinceEpoch}', 'tone': 'navy', 'icon': 'gift', 'screens': ['airtime'], 'active': true, 'route': ''}
        : Map<String, dynamic>.from(_banners[index]);
    final title = TextEditingController(text: str(b['title']));
    final sub = TextEditingController(text: str(b['subtitle']));
    final cta = TextEditingController(text: str(b['cta']));
    final saved = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: DP.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(DP.rXl))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final screens = [for (final e in (b['screens'] is List ? b['screens'] as List : const [])) '$e'];
          final preview = {...b, 'title': title.text.isEmpty ? 'Banner title' : title.text, 'subtitle': sub.text, 'cta': cta.text};
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(index == null ? 'New banner' : 'Edit banner', style: DP.title),
                const SizedBox(height: 12),
                SizedBox(height: 112, child: BannerPreview(preview)),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: DPOutlineButton(
                      label: str(b['imageId']).isEmpty ? 'Use a picture instead' : 'Change picture',
                      icon: Icons.image_outlined,
                      onPressed: () async {
                        final id = await _pickImage();
                        if (id != null) setSheet(() => b['imageId'] = id);
                      },
                    ),
                  ),
                  if (str(b['imageId']).isNotEmpty)
                    IconButton(tooltip: 'Remove picture', onPressed: () => setSheet(() => b['imageId'] = null), icon: const Icon(Icons.delete_outline_rounded, color: DP.red)),
                ]),
                const SizedBox(height: 10),
                const DPLabel('Title'),
                DPField(controller: title, hint: 'e.g. Weekend data deals', maxLength: 60, onChanged: (_) => setSheet(() {})),
                const DPLabel('Small label (optional)'),
                DPField(controller: sub, hint: 'e.g. OFFER', maxLength: 40, onChanged: (_) => setSheet(() {})),
                const DPLabel('Button (optional)'),
                DPField(controller: cta, hint: 'e.g. Buy data', maxLength: 20, onChanged: (_) => setSheet(() {})),
                const DPLabel('Colour'),
                Wrap(spacing: 8, children: [
                  for (final t in _tones)
                    GestureDetector(
                      onTap: () => setSheet(() => b['tone'] = t),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: offerTone(t)),
                          border: Border.all(color: b['tone'] == t ? DP.green : Colors.transparent, width: 3),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 12),
                const DPLabel('Icon'),
                _iconChips(str(b['icon']), (v) => setSheet(() => b['icon'] = v)),
                const SizedBox(height: 12),
                const DPLabel('Show on'),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in {'home': 'Home', ..._screens}.entries)
                    FilterChip(
                      label: Text(e.value),
                      selected: screens.contains(e.key),
                      onSelected: (v) => setSheet(() {
                        final next = [...screens]..remove(e.key);
                        if (v) next.add(e.key);
                        b['screens'] = next;
                      }),
                    ),
                ]),
                const SizedBox(height: 12),
                _routePicker(str(b['route']), (r) => setSheet(() => b['route'] = r)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(_date(DateTime.tryParse(str(b['endsAt']))), style: DP.caption)),
                  TextButton(
                    onPressed: () async {
                      final d = await _pickDate(DateTime.tryParse(str(b['endsAt'])));
                      if (d != null) setSheet(() => b['endsAt'] = d.toUtc().toIso8601String());
                    },
                    child: const Text('Set end date'),
                  ),
                ]),
                const SizedBox(height: 12),
                DPButton(
                  label: 'Done',
                  onPressed: () {
                    if (title.text.trim().isEmpty) {
                      dpSnack(ctx, 'Give the banner a title', error: true);
                      return;
                    }
                    if (screens.isEmpty) {
                      dpSnack(ctx, 'Choose at least one screen', error: true);
                      return;
                    }
                    Navigator.pop(ctx, {...b, 'title': title.text.trim(), 'subtitle': sub.text.trim(), 'cta': cta.text.trim()});
                  },
                ),
              ]),
            ),
          );
        },
      ),
    );
    title.dispose();
    sub.dispose();
    cta.dispose();
    if (saved == null || !mounted) return;
    setState(() {
      if (index == null) {
        _banners.add(saved);
      } else {
        _banners[index] = saved;
      }
    });
  }

  Widget _bannerList(bool canEdit) {
    return Column(children: [
      for (var i = 0; i < _banners.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: DPCard(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(height: 112, child: BannerPreview(_banners[i])),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Text(
                    'On: ${[for (final s in (_banners[i]['screens'] is List ? _banners[i]['screens'] as List : const [])) ({'home': 'Home', ..._screens})['$s'] ?? '$s'].join(', ')}',
                    style: DP.caption,
                  ),
                ),
                Switch(
                  value: _banners[i]['active'] != false,
                  onChanged: canEdit ? (v) => setState(() => _banners[i]['active'] = v) : null,
                ),
                IconButton(tooltip: 'Edit', onPressed: canEdit ? () => _editBanner(i) : null, icon: const Icon(Icons.edit_outlined)),
                IconButton(tooltip: 'Delete', onPressed: canEdit ? () => setState(() => _banners.removeAt(i)) : null, icon: const Icon(Icons.delete_outline_rounded, color: DP.red)),
              ]),
            ]),
          ),
        ),
      if (canEdit && _banners.length < 12)
        DPOutlineButton(label: 'Add a banner', icon: Icons.add_rounded, onPressed: () => _editBanner()),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = adminCan('settings:write');
    return AdminScaffold(
      title: 'Offers',
      breadcrumb: 'Admin / Offers',
      body: AsyncView<Map<String, dynamic>>(
        load: _load,
        builder: (context, _, __) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
          children: [
            const DPBanner(
              'Nigeria. What you set here shows in the app straight away — no update needed.',
              tone: DPTone.info,
              icon: DPIcons.info,
            ),
            const SizedBox(height: 18),
            const DPSectionHeader('Pop-up on Home'),
            _popupCard(canEdit),
            const SizedBox(height: 20),
            const DPSectionHeader('Offer line at the top of each screen'),
            const DPHelper('Leave empty to hide it on that screen.'),
            const SizedBox(height: 8),
            for (final e in _screens.entries) ...[
              DPLabel(e.value),
              DPField(controller: _strip[e.key], hint: 'e.g. Top up 2 numbers today — get ₦20 bonus', maxLength: 90, enabled: canEdit),
              _routePicker(_stripRoute[e.key]!, (r) => setState(() => _stripRoute[e.key] = r)),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 6),
            const DPSectionHeader('Banners'),
            const DPHelper('Small swipeable banners. Choose which screens each one shows on.'),
            const SizedBox(height: 8),
            _bannerList(canEdit),
            const SizedBox(height: 20),
            if (canEdit) ...[
              DPButton(label: 'Save', loading: _saving, onPressed: _saving ? null : () => _save()),
              const SizedBox(height: 8),
              if (_popupOn)
                TextButton(
                  onPressed: _saving ? null : () => _save(showAgain: true),
                  child: const Text('Save and show the pop-up again to everyone'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
