// lib/presentation/widgets/phone_network_card.dart
// The phone number card used by Airtime and Data: network badge (tap to
// change), a large number field and a "use my number" button.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api/session.dart';
import '../../ui/ui.dart';

class PhoneNetworkCard extends StatelessWidget {
  final TextEditingController controller;
  final String? network;
  final List<String> networks;
  final ValueChanged<String> onNetwork;
  final ValueChanged<String> onChanged;
  final String? note;

  const PhoneNetworkCard({
    super.key,
    required this.controller,
    required this.network,
    required this.networks,
    required this.onNetwork,
    required this.onChanged,
    this.note,
  });

  Widget _logo(String? name, double size) {
    final asset = name == null ? null : DPAssets.providerFor(name);
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: DP.blueTint,
        alignment: Alignment.center,
        child: asset == null
            ? Icon(DPIcons.phone, size: size * 0.55, color: DP.navyInk)
            : DPImage(asset, width: size, height: size, fit: BoxFit.cover),
      ),
    );
  }

  Future<void> _pick(BuildContext context) async {
    final n = await dpPickFromList<String>(
      context,
      title: 'Choose network',
      items: networks,
      labelOf: (s) => s,
      leadingOf: (s) => _logo(s, 32),
      selected: network,
    );
    if (n != null) {
      HapticFeedback.selectionClick();
      onNetwork(n);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: DP.surface,
        borderRadius: BorderRadius.circular(DP.rXl),
        border: Border.all(color: DP.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Semantics(
            button: true,
            label: 'Network: ${network ?? 'choose'}',
            child: InkWell(
              key: const ValueKey('network-badge'),
              borderRadius: BorderRadius.circular(DP.rPill),
              onTap: () => _pick(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
                decoration: BoxDecoration(color: DP.borderSoft, borderRadius: BorderRadius.circular(DP.rPill)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  _logo(network, 30),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: DP.ink),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              key: const ValueKey('phone-field'),
              controller: controller,
              keyboardType: TextInputType.phone,
              onChanged: onChanged,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(11)],
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: DP.ink, letterSpacing: 0.6),
              decoration: InputDecoration(
                hintText: '0803 456 7890',
                hintStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: DP.faint),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Use my number',
            style: IconButton.styleFrom(backgroundColor: DP.borderSoft),
            icon: Icon(DPIcons.contact, color: DP.navyInk, size: 20),
            onPressed: () {
              final mine = Session.instance.user?.phone ?? '';
              controller.text = mine;
              onChanged(mine);
            },
          ),
        ]),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
            child: Row(children: [
              const Icon(Icons.check_rounded, size: 14, color: DP.green),
              const SizedBox(width: 4),
              Flexible(child: Text(note!, style: DP.caption.copyWith(fontSize: 11.5, color: DP.green, fontWeight: FontWeight.w600))),
            ]),
          ),
      ]),
    );
  }
}

/// Recent numbers as small chips.
class RecentNumbers extends StatelessWidget {
  final List<Map<String, String>> recent;
  final String current;
  final ValueChanged<Map<String, String>> onPick;
  const RecentNumbers({super.key, required this.recent, required this.current, required this.onPick});

  @override
  Widget build(BuildContext context) {
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: 38,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: recent.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            final c = recent[i];
            return DPChip(
              label: c['phone']!,
              selected: current == c['phone'],
              height: 38,
              leading: Icon(DPIcons.history, size: 15, color: DP.muted),
              onTap: () => onPick(c),
            );
          },
        ),
      ),
    );
  }
}

/// Guesses a Nigerian network from the number's first four digits.
String? guessNigerianNetwork(String v) {
  if (v.length < 4) return null;
  final p = v.substring(0, 4);
  const mtn = ['0803', '0806', '0703', '0706', '0813', '0816', '0810', '0814', '0903', '0906', '0913', '0916'];
  const airtel = ['0802', '0808', '0708', '0812', '0701', '0902', '0901', '0904', '0907', '0912'];
  const glo = ['0805', '0807', '0705', '0815', '0811', '0905', '0915'];
  const nine = ['0809', '0818', '0817', '0909', '0908'];
  if (mtn.contains(p)) return 'MTN';
  if (airtel.contains(p)) return 'Airtel';
  if (glo.contains(p)) return 'Glo';
  if (nine.contains(p)) return '9mobile';
  return null;
}
