// lib/presentation/screens/legal/legal_content.dart
// Dalabapay Privacy Policy and Terms & Conditions (shown in the app and at
// /privacy and /terms on the website). Have a lawyer review before relying
// on them, and update kLegalUpdated when the text changes.

const kLegalUpdated = '29 November 2026';
const kLegalEmail = 'support@dalabapay.com';
const kLegalWhatsApp = '+234 916 320 7050';

class LegalSection {
  final String heading;
  final List<String> body; // paragraphs; lines starting with "• " are bullets
  const LegalSection(this.heading, this.body);
}

class LegalDoc {
  final String title;
  final String intro;
  final List<LegalSection> sections;
  const LegalDoc(this.title, this.intro, this.sections);
}

const kPrivacyPolicy = LegalDoc(
  'Privacy Policy',
  'This Privacy Policy explains what personal information Dalabapay ("Dalabapay", "we", "us") collects when you use the Dalabapay app and website, why we collect it, who we share it with and the choices you have. It applies to customers and agents in Nigeria and Sierra Leone.',
  [
    LegalSection('1. Information we collect', [
      'Information you give us:',
      '• Account details: your full name, email address, phone number, country, profile photo and referral code.',
      '• Security details: your password and 6-digit payment PIN. We store these only in scrambled (hashed) form and can never see them.',
      '• Account upgrade and agent details: identity numbers and documents you choose to send (for example NIN, BVN, national ID, passport, voter\'s card or driver\'s licence), photos of documents, bank account details, business name, address and business licence.',
      '• Payment details: phone numbers, meter numbers, smartcard numbers, exam profile IDs, vehicle details for insurance, and the bank or mobile money accounts you send money to or receive from.',
      '• Messages: what you write to our support team or our in-app assistant, and any dispute reports.',
      'Information we collect automatically:',
      '• Transaction records: amounts, dates, references, status, fees, commissions and balances.',
      '• Device information: device model, operating system, app version, a device identifier used to recognise trusted devices, IP address and notification token.',
      '• Usage information: sign-in times and the screens and features you use, to keep the service secure and improve it.',
      'Fingerprint and face sign-in are handled by your phone. We never receive your fingerprint or face data.',
    ]),
    LegalSection('2. How we use your information', [
      '• To open and run your account, including approving new accounts and account upgrades.',
      '• To process payments you ask for: airtime, data, electricity, cable TV, exam PINs, insurance, international airtime, transfers, withdrawals, wallet top-ups and dollar cards.',
      '• To pay commissions, referral bonuses and agent rewards.',
      '• To verify your identity, apply account limits, and prevent, detect and investigate fraud, money laundering and other crimes.',
      '• To send you receipts, security alerts, one-time codes and service messages. We send promotional messages only where the law allows, and you can turn push notifications off in the app.',
      '• To answer support requests and resolve disputes.',
      '• To meet our legal and regulatory duties, and to improve and secure our service.',
      'We rely on these legal grounds: performing our contract with you, complying with the law, our legitimate interests in running a safe and reliable service, and your consent where we ask for it. You may withdraw consent at any time; this does not affect processing that already happened.',
    ]),
    LegalSection('3. Who we share it with', [
      'We do not sell your personal information. We share it only as needed to provide the service:',
      '• Service providers that complete your payments, such as bill payment aggregators (for example VTpass), mobile network operators, electricity distribution companies, TV providers, exam bodies and insurers.',
      '• Banks, payment and mobile money partners that hold or move money (for example our account-number bank partner in Nigeria, Monime, Orange Money and Afrimoney in Sierra Leone) and our card issuing partner.',
      '• Technology providers that host our systems, store data, send SMS, email and push notifications, verify phone numbers or power our in-app assistant. They may only use your data to provide their service to us.',
      '• Regulators, law enforcement, courts and other authorities when the law requires it or to protect our customers and the public from fraud or harm.',
      '• A buyer or successor if Dalabapay is reorganised, merged or sold, under the same protections as this policy.',
    ]),
    LegalSection('4. International transfers', [
      'Some of our providers store or process data outside Nigeria or Sierra Leone. When that happens we take reasonable steps, including contractual safeguards, to make sure your information receives an adequate level of protection as required by applicable data protection law.',
    ]),
    LegalSection('5. How long we keep it', [
      'We keep your account information while your account is open. After it is closed we keep transaction records and identity information for as long as the law requires (in Nigeria, financial and identity records are generally kept for at least 5 years) and to handle disputes and legal claims. We then delete or anonymise it. Documents sent for account upgrades are kept only as long as needed for these purposes.',
    ]),
    LegalSection('6. How we protect it', [
      'We use encryption in transit, hashed passwords and PINs, access controls, device checks, activity logs and staff permissions to protect your information. No system is perfectly secure, so please keep your password and PIN private. Dalabapay staff will never ask for them.',
    ]),
    LegalSection('7. Your rights', [
      'Subject to the law, you can:',
      '• ask for a copy of the personal information we hold about you;',
      '• ask us to correct information that is wrong or incomplete;',
      '• ask us to delete your information, unless we must keep it by law;',
      '• object to or ask us to restrict certain processing;',
      '• ask us to send your information to you or another provider in a usable format;',
      '• withdraw consent you have given.',
      'To use these rights, contact us using the details below. We may need to confirm your identity first. In Nigeria you may also complain to the Nigeria Data Protection Commission (NDPC). In Sierra Leone you may contact the relevant authority under applicable law.',
    ]),
    LegalSection('8. Children', [
      'Dalabapay is for people aged 18 and over. We do not knowingly open accounts for children. If you believe a child has an account, contact us and we will close it.',
    ]),
    LegalSection('9. Changes to this policy', [
      'We may update this policy from time to time. We will show the new date at the top and, for important changes, tell you in the app or by email before they take effect.',
    ]),
    LegalSection('10. Contact us', [
      'Email: $kLegalEmail',
      'WhatsApp: $kLegalWhatsApp',
      'In the app: Profile → Help & Support.',
    ]),
  ],
);

const kTermsAndConditions = LegalDoc(
  'Terms & Conditions',
  'These Terms & Conditions ("Terms") are an agreement between you and Dalabapay ("Dalabapay", "we", "us") for using the Dalabapay app, website and services (the "Service"). By creating an account or using the Service you agree to these Terms and to our Privacy Policy. If you do not agree, please do not use the Service.',
  [
    LegalSection('1. Who can use Dalabapay', [
      '• You must be at least 18 years old and able to enter a binding contract.',
      '• You must give true, current and complete information and keep it up to date.',
      '• You may have only one personal account. Accounts are for your own use and may not be sold or transferred.',
      '• The Service is offered in Nigeria and Sierra Leone. Some services are only available in one country.',
    ]),
    LegalSection('2. Your account and security', [
      '• Keep your password, payment PIN, one-time codes and phone safe. Never share them, including with anyone who says they work for Dalabapay.',
      '• You are responsible for activity on your account done with your credentials, PIN or trusted device.',
      '• Tell us immediately at $kLegalEmail or on WhatsApp ($kLegalWhatsApp) if you think your account or phone has been compromised. We will help secure it.',
      '• New accounts may need approval before they can make payments.',
    ]),
    LegalSection('3. Account levels and limits', [
      'Each account has a level (tier) with a daily spending limit and a maximum wallet balance. New accounts start on Tier 1 with lower limits. You can ask to upgrade by giving the information we request (for example an ID document, bank account or business licence). We review requests and may approve or decline them. We may also set limits for a particular account, change the limits for any tier, or lower an account\'s level where required for security or by law.',
    ]),
    LegalSection('4. Your wallet', [
      '• Your Dalabapay wallet holds money you add for use on the Service. Dalabapay is not a bank, and your wallet is not a bank deposit account and does not earn interest. Money is held with our licensed banking and payment partners.',
      '• You can add money by bank transfer, card or mobile money where available. Money is credited when we receive confirmation from our partner.',
      '• Your wallet balance must not go below zero. If money is credited to you by mistake, or a payment you received is reversed, we may debit your wallet to correct it.',
      '• Withdrawals and transfers go to the account details you enter. Check them carefully: we cannot always recover money sent to the wrong account.',
    ]),
    LegalSection('5. Payments and bills', [
      '• Before you confirm a payment, check the details (network, phone number, meter number, smartcard number, plan, amount, recipient). Once confirmed with your PIN, a payment usually cannot be cancelled.',
      '• We send your payment to the relevant provider. Delivery of airtime, data, electricity tokens, TV subscriptions, PINs and other services depends on that provider.',
      '• If a payment fails, the amount is returned to your wallet. If a payment is pending, we keep checking with the provider and either complete it or refund it.',
      '• If a payment was delivered to the details you entered, we cannot refund it because of a mistake in those details.',
      '• Prices, plans and availability are set by providers and may change without notice.',
      '• Fees, if any, are shown before you confirm.',
    ]),
    LegalSection('6. Earnings, referrals and the Agent Programme', [
      '• Commissions: you may earn a commission on eligible purchases. Rates are shown in the app and may change.',
      '• Referrals: you may earn a bonus when people you invite join and meet the stated conditions.',
      '• Agent Programme: eligible users can apply to become agents. Approved agents earn extra commission on purchases and one-off bonuses when their total purchase volume in a calendar month reaches a target level. Levels, targets, percentages and bonuses are shown in the app; volume resets at the start of each month.',
      '• Earnings are paid into your earnings balance and can be moved to your wallet once they reach the minimum shown.',
      '• We may change, pause or end any commission, referral or agent offer, but earnings already credited remain yours unless clause 6 below applies.',
      '• Earnings or agent status obtained through fraud, fake accounts, self-referral, reversed or refunded transactions, or any abuse of the programme may be cancelled and reversed, and agent status may be removed.',
    ]),
    LegalSection('7. Things you must not do', [
      '• Use the Service for anything illegal, including fraud, money laundering, terrorist financing or buying prohibited goods or services.',
      '• Give false information or documents, or use someone else\'s identity or account.',
      '• Try to get around limits, security checks or our systems, or interfere with the Service.',
      '• Use the Service in a way that could harm Dalabapay, our partners or other users.',
    ]),
    LegalSection('8. Suspension and closing your account', [
      'We may restrict, suspend or close your account, hold funds or reverse transactions if we reasonably believe you have broken these Terms, there is fraud or a security risk, or the law or a regulator requires it. Where allowed, we will tell you why. You may close your account at any time by contacting us; any remaining balance will be returned to you after checks, less any amounts you owe us.',
    ]),
    LegalSection('9. Disputes and complaints', [
      'If something goes wrong, report it in the app (transaction → Report an issue) or contact support as soon as possible, ideally within 30 days of the transaction. Please include the payment reference. We will investigate and respond, and correct any error we are responsible for.',
    ]),
    LegalSection('10. Our responsibility', [
      '• We provide the Service with reasonable care and skill, but we do not guarantee it will always be available or error-free. Services may be interrupted for maintenance or by events outside our control (for example provider, bank, network or power failures).',
      '• To the extent the law allows, we are not liable for indirect or consequential losses, lost profits, or losses caused by your mistakes, a provider\'s failure, or events outside our reasonable control.',
      '• Our total liability for any claim is limited to the amount of the transaction concerned.',
      '• Nothing in these Terms limits rights you have under consumer protection law that cannot be excluded.',
    ]),
    LegalSection('11. Changes to these Terms', [
      'We may update these Terms from time to time. We will show the new date at the top and, for important changes, tell you in the app or by email before they take effect. If you keep using the Service after that, you accept the new Terms.',
    ]),
    LegalSection('12. Governing law', [
      'If you use Dalabapay in Nigeria, these Terms are governed by the laws of the Federal Republic of Nigeria. If you use Dalabapay in Sierra Leone, they are governed by the laws of Sierra Leone. We will first try to resolve any dispute with you informally.',
    ]),
    LegalSection('13. Contact us', [
      'Email: $kLegalEmail',
      'WhatsApp: $kLegalWhatsApp',
      'In the app: Profile → Help & Support.',
    ]),
  ],
);
