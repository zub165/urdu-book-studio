// Web access paywall for Book Writer & Publisher (Urdu Book Studio).
// Keys/codes must stay in sync with lib/web/web_paywall.dart.
window.PAYWALL_CONFIG = {
  appName: 'Book Writer & Publisher',
  paypalMeUrl: 'https://paypal.me/innovatorgeneration/4.99',
  amount: '4.99',
  priceLabel: '$4.99 USD — one-time, this browser',
  contactEmail: 'zub165@yahoo.com',
  emailSubject: 'Urdu Book Studio web access',
  // shared_preferences on web stores keys as "flutter.<key>" with a JSON value.
  storageKey: 'flutter.urdu_book_studio_web_paid_v1',
  appPath: '/urdu-book-studio/app/',
  unlockCodes: ['URDU-WEB-2026', 'UBS-WEB-UNLOCK', 'UBS-ADMIN-786'],
  adminHashes: {
    'zub165@yahoo.com': '6ef937c819981c8764d467d258588b94bd7fc9ff64a9ed590ae19609647e9c3a',
    'admin': 'f138f07253dd1e82e4cf1ee90788004d0c7c7a7b3cb7207379d8468c1ab3d4f8'
  }
};
