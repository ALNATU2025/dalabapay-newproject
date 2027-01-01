// lib/ui/dp_africa.dart
// "Choose your country": every African country, with a searchable list.
// Only the countries in [supportedCountries] can open an account; picking
// any other one shows that Dalabapay isn't available there yet.
import 'package:flutter/material.dart';

import 'dp_tokens.dart';

class AfricanCountry {
  final String code; // ISO 3166-1 alpha-2
  final String name;
  const AfricanCountry(this.code, this.name);

  /// Emoji flag from the two-letter code.
  String get flag => String.fromCharCodes(code.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65));
}

/// Countries where Dalabapay accounts can be opened. The app's own code for
/// Sierra Leone is "SL" (the same as ISO).
const supportedCountries = {'NG', 'SL'};

bool isSupportedCountry(String code) => supportedCountries.contains(code);

const africanCountries = [
  AfricanCountry('DZ', 'Algeria'),
  AfricanCountry('AO', 'Angola'),
  AfricanCountry('BJ', 'Benin'),
  AfricanCountry('BW', 'Botswana'),
  AfricanCountry('BF', 'Burkina Faso'),
  AfricanCountry('BI', 'Burundi'),
  AfricanCountry('CV', 'Cabo Verde'),
  AfricanCountry('CM', 'Cameroon'),
  AfricanCountry('CF', 'Central African Republic'),
  AfricanCountry('TD', 'Chad'),
  AfricanCountry('KM', 'Comoros'),
  AfricanCountry('CG', 'Congo'),
  AfricanCountry('CI', "Côte d'Ivoire"),
  AfricanCountry('CD', 'DR Congo'),
  AfricanCountry('DJ', 'Djibouti'),
  AfricanCountry('EG', 'Egypt'),
  AfricanCountry('GQ', 'Equatorial Guinea'),
  AfricanCountry('ER', 'Eritrea'),
  AfricanCountry('SZ', 'Eswatini'),
  AfricanCountry('ET', 'Ethiopia'),
  AfricanCountry('GA', 'Gabon'),
  AfricanCountry('GM', 'Gambia'),
  AfricanCountry('GH', 'Ghana'),
  AfricanCountry('GN', 'Guinea'),
  AfricanCountry('GW', 'Guinea-Bissau'),
  AfricanCountry('KE', 'Kenya'),
  AfricanCountry('LS', 'Lesotho'),
  AfricanCountry('LR', 'Liberia'),
  AfricanCountry('LY', 'Libya'),
  AfricanCountry('MG', 'Madagascar'),
  AfricanCountry('MW', 'Malawi'),
  AfricanCountry('ML', 'Mali'),
  AfricanCountry('MR', 'Mauritania'),
  AfricanCountry('MU', 'Mauritius'),
  AfricanCountry('MA', 'Morocco'),
  AfricanCountry('MZ', 'Mozambique'),
  AfricanCountry('NA', 'Namibia'),
  AfricanCountry('NE', 'Niger'),
  AfricanCountry('NG', 'Nigeria'),
  AfricanCountry('RW', 'Rwanda'),
  AfricanCountry('ST', 'São Tomé and Príncipe'),
  AfricanCountry('SN', 'Senegal'),
  AfricanCountry('SC', 'Seychelles'),
  AfricanCountry('SL', 'Sierra Leone'),
  AfricanCountry('SO', 'Somalia'),
  AfricanCountry('ZA', 'South Africa'),
  AfricanCountry('SS', 'South Sudan'),
  AfricanCountry('SD', 'Sudan'),
  AfricanCountry('TZ', 'Tanzania'),
  AfricanCountry('TG', 'Togo'),
  AfricanCountry('TN', 'Tunisia'),
  AfricanCountry('UG', 'Uganda'),
  AfricanCountry('ZM', 'Zambia'),
  AfricanCountry('ZW', 'Zimbabwe'),
];

AfricanCountry? africanCountry(String? code) {
  for (final c in africanCountries) {
    if (c.code == code) return c;
  }
  return null;
}

/// Opens the full list (with search) and returns the chosen country.
Future<AfricanCountry?> pickAfricanCountry(BuildContext context, {String? selected}) {
  return showModalBottomSheet<AfricanCountry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: DP.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (_) => _CountrySheet(selected: selected),
  );
}

class _CountrySheet extends StatefulWidget {
  final String? selected;
  const _CountrySheet({this.selected});

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  final _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = q.isEmpty ? africanCountries : africanCountries.where((c) => c.name.toLowerCase().contains(q)).toList();
    return FractionallySizedBox(
      heightFactor: 0.9,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          key: const ValueKey('country-sheet'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(width: 40, height: 5, decoration: BoxDecoration(color: DP.border, borderRadius: BorderRadius.circular(3))),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Choose your country', style: DP.title.copyWith(fontSize: 20))),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
            ]),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('country-search'),
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search ${africanCountries.length} countries',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: DP.borderSoft,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
              child: Text('AFRICA', style: DP.caption.copyWith(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.8)),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(child: Text('No country matches "$_q"', style: DP.caption))
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => Divider(height: 1, color: DP.border),
                      itemBuilder: (_, i) {
                        final c = list[i];
                        final on = c.code == widget.selected;
                        return ListTile(
                          key: ValueKey('country-${c.code}'),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                          title: Text(c.name, style: DP.bodyStrong.copyWith(fontSize: 15.5)),
                          trailing: on ? const Icon(Icons.check_circle_rounded, color: DP.green) : null,
                          onTap: () => Navigator.pop(context, c),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
