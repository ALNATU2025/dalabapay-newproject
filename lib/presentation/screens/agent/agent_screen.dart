// lib/presentation/screens/agent/agent_screen.dart
// Agent programme: apply to become an agent, then track this month's sales
// against the target levels. Agents earn extra commission on every purchase
// at their level, plus a one-off bonus when they reach each target.
//   GET /api/agent · POST /api/agent/apply { businessName, address }
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/api/api.dart';
import '../../../core/api/session.dart';
import '../../../core/format.dart';
import '../../../ui/ui.dart';
import '../../widgets/async_view.dart';

const _green = Color(0xFF10B981);
const _blue = Color(0xFF2563EB);
const _violet = Color(0xFF8B5CF6);
const _levelColors = [Color(0xFF64748B), Color(0xFFCD7F32), Color(0xFF94A3B8), Color(0xFFF59E0B), Color(0xFF8B5CF6)];

Color _levelColor(int i) => _levelColors[i.clamp(0, _levelColors.length - 1)];

class AgentScreen extends StatefulWidget {
  const AgentScreen({super.key});

  @override
  State<AgentScreen> createState() => _AgentScreenState();
}

class _AgentScreenState extends State<AgentScreen> {
  final _business = TextEditingController();
  final _address = TextEditingController();
  bool _applying = false;
  Key _key = UniqueKey();

  @override
  void dispose() {
    _business.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _load() async => asMap(await api.get('/api/agent'));

  Future<void> _apply() async {
    if (_business.text.trim().length < 2 || _address.text.trim().length < 5) {
      dpSnack(context, 'Enter your business name and where you sell from', error: true);
      return;
    }
    setState(() => _applying = true);
    try {
      final d = asMap(await api.post('/api/agent/apply', {'businessName': _business.text.trim(), 'address': _address.text.trim()}));
      if (!mounted) return;
      dpSnack(context, d['status'] == 'active' ? 'Welcome, agent!' : 'Application sent — we\'ll notify you', success: true);
      Session.instance.refreshQuietly();
      setState(() => _key = UniqueKey());
    } catch (e) {
      if (mounted) dpSnack(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Column(
          children: [
            const DPTopBar(title: 'Agent Programme'),
            Expanded(
              child: AsyncView<Map<String, dynamic>>(
                key: _key,
                load: _load,
                builder: (context, d, reload) => RefreshIndicator(
                  color: DP.green,
                  onRefresh: reload,
                  child: d['status'] == 'active' ? _active(d) : _join(d),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _m(Map<String, dynamic> d, dynamic v) => DP.moneyIn(toDouble(v), str(d['currency'], 'NGN'), decimals: false);

  // ── Not an agent yet ─────────────────────────────────────

  Widget _join(Map<String, dynamic> d) {
    final status = str(d['status'], 'none');
    final levels = asList(d['levels']);
    final canApply = d['canApply'] == true;
    final minTier = toInt(d['minTier']);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        DPAppear(
          scaleFrom: 0.96,
          child: _HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.storefront_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 6),
                    Text('Agent Programme', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                  ]),
                ),
                const SizedBox(height: 14),
                const Text('Sell more.\nEarn a lot more.', style: TextStyle(color: Colors.white, fontSize: 28, height: 1.1, fontWeight: FontWeight.w900, letterSpacing: -0.6)),
                const SizedBox(height: 8),
                Text(
                  'Normal users earn a small commission. Agents earn extra on every purchase and get cash bonuses each month when they hit sales targets.',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.85), height: 1.45),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _Perk(icon: Icons.trending_up_rounded, title: 'Up to ${_maxExtra(levels)}%', text: 'extra on every sale', hue: _green)),
          const SizedBox(width: 10),
          Expanded(child: _Perk(icon: Icons.emoji_events_rounded, title: 'Monthly', text: 'target bonuses', hue: const Color(0xFFF59E0B))),
          const SizedBox(width: 10),
          Expanded(child: _Perk(icon: Icons.support_agent_rounded, title: 'Priority', text: 'agent support', hue: _violet)),
        ]),
        const SizedBox(height: 20),
        Text('Levels & targets', style: DP.bodyStrong.copyWith(fontSize: 16)),
        const SizedBox(height: 4),
        Text('Your level is set by your total purchases this month. Targets reset on the 1st.', style: DP.caption),
        const SizedBox(height: 10),
        _LevelsTable(levels: levels, money: (v) => _m(d, v), current: null),
        const SizedBox(height: 20),
        if (status == 'pending')
          DPBanner('Your application for ${str(d['businessName'])} is being reviewed. We\'ll notify you when it\'s done.', tone: DPTone.info)
        else ...[
          if (status == 'rejected' && str(d['rejectionReason']).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: DPBanner('Your last application wasn\'t approved: ${str(d['rejectionReason'])}. You can apply again.', tone: DPTone.warning),
            ),
          if (!canApply && toInt(d['tier']) < minTier) ...[
            DPBanner('Agents need Tier $minTier or higher. Upgrade your account level first.', tone: DPTone.info),
            const SizedBox(height: 12),
            DPButton(label: 'Upgrade my account', icon: DPIcons.forward, onPressed: () => Navigator.pushNamed(context, '/tiers').then((_) => setState(() => _key = UniqueKey()))),
          ] else if (d['enabled'] == false)
            const DPBanner('The agent programme is closed for new applications right now.', tone: DPTone.info)
          else
            DPBrandPanel(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Apply now', style: DP.bodyStrong.copyWith(fontSize: 16)),
                  const SizedBox(height: 12),
                  const DPLabel('Business or shop name'),
                  DPField(controller: _business, hint: 'e.g. Ada Stores'),
                  const SizedBox(height: 10),
                  const DPLabel('Where do you sell from?'),
                  DPField(controller: _address, hint: 'Shop address, market or area', maxLines: 2),
                  const SizedBox(height: 16),
                  DPButton(label: 'Apply to become an agent', loading: _applying, onPressed: _applying ? null : _apply),
                  const SizedBox(height: 8),
                  Text('By applying you agree to the Agent Programme terms in our Terms & Conditions.', style: DP.caption),
                ],
              ),
            ),
        ],
      ],
    );
  }

  static String _maxExtra(List<dynamic> levels) {
    var m = 0.0;
    for (final l in levels) {
      m = math.max(m, toDouble(asMap(l)['extraPercent']));
    }
    return m == m.roundToDouble() ? m.toStringAsFixed(0) : m.toString();
  }

  // ── Active agent ─────────────────────────────────────────

  Widget _active(Map<String, dynamic> d) {
    final levels = asList(d['levels']).map(asMap).toList();
    final li = toInt(d['level']);
    final level = levels.isEmpty ? <String, dynamic>{} : levels[li];
    final next = d['nextLevel'] == null ? null : levels[toInt(d['nextLevel'])];
    final volume = toDouble(d['volume']);
    final from = toDouble(level['monthlyVolume']);
    final to = next == null ? volume : toDouble(next['monthlyVolume']);
    final progress = next == null ? 1.0 : ((volume - from) / math.max(1, to - from)).clamp(0.0, 1.0);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        DPAppear(
          scaleFrom: 0.96,
          child: _HeroCard(
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 1100),
                    curve: Curves.easeOutCubic,
                    builder: (context, p, _) => CustomPaint(
                      painter: _RingPainter(p),
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.workspace_premium_rounded, color: _levelColor(li) == const Color(0xFF64748B) ? Colors.white : _levelColor(li), size: 26),
                          Text(str(level['name']), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                          Text('${(p * 100).round()}%', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
                        ]),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(str(d['businessName'], 'Agent'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('Sales this month', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(_m(d, volume), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        next == null
                            ? 'Top level reached — amazing!'
                            : '${_m(d, d['toNext'])} more to reach ${str(next['name'])} and get a ${_m(d, next['bonus'])} bonus',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.5, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _Perk(icon: Icons.payments_rounded, title: _m(d, d['earned']), text: 'agent earnings this month', hue: _green)),
          const SizedBox(width: 10),
          Expanded(child: _Perk(icon: Icons.trending_up_rounded, title: '+${toDouble(level['extraPercent'])}%', text: 'extra on every sale now', hue: _blue)),
        ]),
        const SizedBox(height: 20),
        Text('Your targets this month', style: DP.bodyStrong.copyWith(fontSize: 16)),
        const SizedBox(height: 4),
        Text('Bonuses are paid to your earnings automatically. Targets reset on the 1st.', style: DP.caption),
        const SizedBox(height: 10),
        _LevelsTable(levels: levels, money: (v) => _m(d, v), current: li),
        const SizedBox(height: 16),
        DPOutlineButton(label: 'Move earnings to wallet', icon: DPIcons.forward, onPressed: () => Navigator.pushNamed(context, '/commission')),
      ],
    );
  }
}

/// Flowing gradient card with the floating logo.
class _HeroCard extends StatelessWidget {
  final Widget child;
  const _HeroCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: DP.isDark
              ? const [Color(0xFF3B1C7A), Color(0xFF12307A), Color(0xFF0B3B33)]
              : const [Color(0xFF7C3AED), Color(0xFF2563EB), Color(0xFF079A68)],
        ),
        boxShadow: [BoxShadow(color: _violet.withValues(alpha: 0.30), blurRadius: 28, offset: const Offset(0, 12))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(children: [
          Positioned(right: -24, bottom: -30, child: Opacity(opacity: 0.12, child: Transform.rotate(angle: -0.2, child: const DPLogoMark(size: 160)))),
          Padding(padding: const EdgeInsets.all(20), child: child),
        ]),
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color hue;
  const _Perk({required this.icon, required this.title, required this.text, required this.hue});

  @override
  Widget build(BuildContext context) {
    return DPBrandPanel(
      radius: 18,
      markSize: 70,
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [hue, Color.lerp(hue, _blue, 0.5)!])),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
          const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: DP.ink))),
          Text(text, style: DP.caption, maxLines: 2),
        ],
      ),
    );
  }
}

class _LevelsTable extends StatelessWidget {
  final List<dynamic> levels;
  final String Function(dynamic) money;
  final int? current;
  const _LevelsTable({required this.levels, required this.money, required this.current});

  @override
  Widget build(BuildContext context) {
    return DPBrandPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < levels.length; i++) ...[
            if (i > 0) Divider(height: 1, color: DP.borderSoft),
            Builder(builder: (_) {
              final l = asMap(levels[i]);
              final here = current == i;
              final reached = l['reached'] == true && current != null;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _levelColor(i).withValues(alpha: reached || current == null ? 0.18 : 0.08),
                        border: here ? Border.all(color: _levelColor(i), width: 2) : null,
                      ),
                      child: Icon(reached ? Icons.check_rounded : Icons.workspace_premium_rounded, size: 18, color: _levelColor(i)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${str(l['name'])}${here ? ' · you' : ''}', style: DP.bodyStrong),
                          Text(
                            toDouble(l['monthlyVolume']) == 0 ? 'From your first sale' : 'Sell ${money(l['monthlyVolume'])} in a month',
                            style: DP.caption,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('+${toDouble(l['extraPercent'])}%', style: TextStyle(fontWeight: FontWeight.w800, color: DP.green)),
                        if (toDouble(l['bonus']) > 0)
                          Text(
                            l['bonusPaid'] == true ? 'Bonus paid ✓' : '${money(l['bonus'])} bonus',
                            style: DP.caption.copyWith(fontWeight: FontWeight.w600, color: l['bonusPaid'] == true ? DP.green : null),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double p;
  _RingPainter(this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(6);
    canvas.drawArc(r, 0, 2 * math.pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..color = Colors.white.withValues(alpha: 0.18));
    canvas.drawArc(r, -math.pi / 2, 2 * math.pi * p, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [Color(0xFF6EE7B7), Colors.white, Color(0xFF6EE7B7)]).createShader(r));
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.p != p;
}
