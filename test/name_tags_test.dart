import 'package:flutter_test/flutter_test.dart';

import 'package:dalabapay/presentation/screens/admin/admin_widgets.dart';

void main() {
  test('name tags preview', () {
    expect(previewNameTags('{NAME}, is the rice ready?'), 'ALUSINE, is the rice ready?');
    expect(previewNameTags('Happy holiday, {name}.'), 'Happy holiday, Alusine.');
    expect(previewNameTags('Dear {fullname}'), 'Dear Alusine Kamara');
  });
}
