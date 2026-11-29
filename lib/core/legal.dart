// lib/core/legal.dart
// Privacy Policy and Terms & Conditions text, shown in the app (Profile →
// Security) and on the website at /privacy and /terms.
//
// Before publishing: replace the [bracketed] details with your registered
// company name and address, and have a lawyer in Nigeria and Sierra Leone
// review both documents.

class LegalSection {
  final String heading;
  final String body;
  const LegalSection(this.heading, this.body);
}

class LegalDoc {
  final String title;
  final String updated;
  final String intro;
  final List<LegalSection> sections;
  const LegalDoc(this.title, this.updated, this.intro, this.sections);
}

const _company = '[Company legal name]';
const _address = '[Registered office address]';
const _email = 'support@dalabapay.com';
const _whatsapp = '+234 916 320 7050';
const _updated = '29 November 2026';

const kPrivacyPolicy = LegalDoc(
  'Privacy Policy',
  _updated,
  'This policy explains what personal information Dalabapay collects, why we collect it, who we share it with and the choices you have. '
      'Dalabapay is operated by $_company ("Dalabapay", "we", "us"), $_address. By using the Dalabapay app or website you agree to this policy.',
  [
    LegalSection(
      '1. Information we collect',
      '• Account details: your full name, email address, phone number, country, password (stored only in scrambled form) and payment PIN (also scrambled).\n'
          '• Identity and upgrade details: when you upgrade your account level we collect what you send us, such as your NIN, BVN or other ID number, ID photos, selfie, bank account details or business licence.\n'
          '• Transaction details: wallet top-ups, withdrawals, transfers, bill payments, the phone, meter, smartcard or account numbers you pay to, amounts, references and dates.\n'
          '• Device and usage details: device model, operating system, app version, a device identifier used to recognise trusted devices, IP address, sign-in times, and crash or error reports.\n'
          '• Notifications: a push token so we can send payment alerts to your phone.\n'
          '• Support: messages you send us in chat, by email or on WhatsApp.\n'
          '• Profile photo, if you choose to add one.\n'
          'Fingerprint or face sign-in is handled by your phone. We never receive or store your fingerprint or face data.',
    ),
    LegalSection(
      '2. How we use your information',
      '• To create and run your account and wallet, and to carry out the payments you ask for.\n'
          '• To verify your identity, set your account level and limits, and meet our legal duties (including anti-money-laundering and counter-terrorist-financing rules).\n'
          '• To keep your account safe: detecting fraud, unusual activity and unrecognised devices, and sending one-time codes.\n'
          '• To send you receipts, payment alerts and important service messages.\n'
          '• To pay commissions, referral rewards and bonuses.\n'
          '• To answer support requests and settle disputes.\n'
          '• To improve the app, fix problems and understand how our services are used.\n'
          '• To send you news and offers, only if you have not turned them off.',
    ),
    LegalSection(
      '3. Legal basis',
      'We process your information because it is needed to provide the service you signed up for (contract), because the law requires it (for example identity checks and record keeping), for our legitimate interests in running a safe and reliable service, or with your consent (which you can withdraw at any time, for example push notifications).',
    ),
    LegalSection(
      '4. Who we share it with',
      'We do not sell your personal information. We share only what is needed with:\n'
          '• Payment and banking partners that hold or move money for us (for example Kuda in Nigeria and Monime for Orange Money, Afrimoney and bank payments in Sierra Leone).\n'
          '• Bill payment partners that deliver airtime, data, electricity tokens, TV subscriptions, exam PINs and insurance (for example VTpass). They receive the number you are paying to and the amount.\n'
          '• Card partners, if you use a dollar card.\n'
          '• Service providers that host our servers and database, send text messages, one-time codes and push notifications (for example Google Firebase).\n'
          '• Regulators, law enforcement, courts or other authorities when the law requires it.\n'
          '• A buyer or successor if our business is sold or merged, under the same protections.\n'
          'These partners may only use your information to provide their service to us.',
    ),
    LegalSection(
      '5. International transfers',
      'Some of our service providers store or process data outside Nigeria and Sierra Leone. When that happens we use providers that protect it to a standard at least equal to the law where you live.',
    ),
    LegalSection(
      '6. How long we keep it',
      'We keep your account information while your account is open. After it is closed, we keep transaction and identity records for as long as the law requires (usually at least 5 years in Nigeria), then delete or anonymise them.',
    ),
    LegalSection(
      '7. Security',
      'Passwords and PINs are stored in scrambled (hashed) form, connections are encrypted, and access to customer data is limited to staff who need it, with every admin action logged. No system is perfectly secure, so please keep your password, PIN and one-time codes private. Dalabapay staff will never ask for them.',
    ),
    LegalSection(
      '8. Your rights',
      'Depending on where you live, you can ask to see the information we hold about you, correct it, delete it, restrict or object to how we use it, or receive a copy. You can also withdraw consent you gave us. Some information must be kept by law even if you ask us to delete it. To make a request, contact us using the details below. In Nigeria you may also complain to the Nigeria Data Protection Commission.',
    ),
    LegalSection(
      '9. Children',
      'Dalabapay is for people aged 18 and over. We do not knowingly open accounts for children. If you believe a child has an account, please tell us.',
    ),
    LegalSection(
      '10. Changes to this policy',
      'We may update this policy. If the changes are important we will tell you in the app or by email before they take effect. The date at the top shows the latest version.',
    ),
    LegalSection(
      '11. Contact us',
      'Email: $_email\nWhatsApp: $_whatsapp\nIn the app: Help & Support\nPost: $_company, $_address',
    ),
  ],
);

const kTermsAndConditions = LegalDoc(
  'Terms & Conditions',
  _updated,
  'These terms are an agreement between you and $_company ("Dalabapay", "we", "us") for using the Dalabapay app and website. '
      'Please read them carefully. By creating an account or using Dalabapay you agree to them.',
  [
    LegalSection(
      '1. Who can use Dalabapay',
      'You must be at least 18, live in Nigeria or Sierra Leone, and give us true and complete information. You may have only one personal account. We may approve, refuse or close accounts in line with these terms and the law.',
    ),
    LegalSection(
      '2. Your account and security',
      'Keep your password, payment PIN and one-time codes secret, and do not let anyone else use your account. You are responsible for payments made with your PIN, password or fingerprint/face sign-in. Tell us at once if you think someone else has access to your account; we will help secure it.',
    ),
    LegalSection(
      '3. Account levels and limits',
      'New accounts start on Tier 1 with small daily spending and balance limits. You can move to a higher tier by sending the documents asked for in the app (for example your NIN or BVN, bank account or business licence). We review upgrades and may approve or decline them. We may change tier limits, or set limits for a particular account, to meet legal requirements or to protect you and Dalabapay.',
    ),
    LegalSection(
      '4. Your wallet',
      'Your wallet holds money for paying bills and making transfers. It is not a bank account and does not earn interest. Money is added by bank transfer, mobile money or other methods shown in the app, and appears once our partner confirms it. Balances are shown in Naira (Nigeria) or Leones (Sierra Leone).',
    ),
    LegalSection(
      '5. Payments and services',
      'We let you buy airtime, data, electricity, TV subscriptions, exam PINs, insurance and international airtime, and send money to banks and mobile money wallets. Check the details (phone, meter, smartcard or account number and amount) before you confirm: we deliver to exactly what you enter and cannot always reverse a payment sent to a wrong number. Services are delivered through partner providers; delivery is usually instant but may sometimes be delayed by the provider.',
    ),
    LegalSection(
      '6. Fees, commissions and rewards',
      'Any fee is shown before you confirm a payment. Commissions, referral rewards and bonuses are paid as described in the app, may change from time to time, and may be withheld or reversed if they were earned by mistake, fraud or abuse.',
    ),
    LegalSection(
      '7. Failed, pending and disputed payments',
      'If a payment fails, the money is returned to your wallet. If it is pending, we check its status with the provider and either complete it or refund it. If something goes wrong, report it from the transaction in the app (Report an issue) within 30 days and we will investigate and reply.',
    ),
    LegalSection(
      '8. Things you must not do',
      'Do not use Dalabapay for anything illegal, including fraud, money laundering, terrorist financing or paying for illegal goods; do not use someone else\'s identity or payment details; do not try to hack, overload or copy the app; and do not abuse referrals, bonuses or errors in our favour or yours.',
    ),
    LegalSection(
      '9. Suspending or closing accounts',
      'We may freeze, limit or close an account, or hold a payment, if we suspect fraud or a breach of these terms, if the law or a regulator requires it, or to protect you or others. Where the law allows, we will tell you why. You can close your account at any time by contacting us; any remaining balance will be returned to you after any checks the law requires.',
    ),
    LegalSection(
      '10. Our responsibility',
      'We work hard to keep Dalabapay available and accurate, but we do not promise it will always be uninterrupted or free of errors. As far as the law allows, we are not responsible for losses caused by things outside our control (such as network, bank or provider outages), by wrong details you entered, or by you sharing your login details. Nothing in these terms limits rights you have under consumer protection law.',
    ),
    LegalSection(
      '11. Privacy',
      'Our Privacy Policy explains how we use your personal information. It is part of these terms.',
    ),
    LegalSection(
      '12. Changes to these terms',
      'We may update these terms. We will tell you about important changes in the app or by email before they take effect. If you keep using Dalabapay after that, you accept the new terms.',
    ),
    LegalSection(
      '13. Governing law',
      'These terms are governed by the laws of the Federal Republic of Nigeria for Nigerian accounts and the laws of Sierra Leone for Sierra Leonean accounts. We will first try to settle any disagreement with you directly; if we cannot, it may be taken to the courts of that country.',
    ),
    LegalSection(
      '14. Contact us',
      'Email: $_email\nWhatsApp: $_whatsapp\nIn the app: Help & Support\nPost: $_company, $_address',
    ),
  ],
);
