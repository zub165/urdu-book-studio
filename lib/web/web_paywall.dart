import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class WebAdmin {
  const WebAdmin({required this.email, required this.passwordHash});

  final String email;
  final String passwordHash;
}

class WebPaywallConfig {
  static const appName = 'Urdu Book Studio';
  static const priceLabel = '\$4.99 USD';
  static const paypalMeUrl = 'https://paypal.me/innovatorgeneration/4.99';
  static const contactEmail = 'zub165@yahoo.com';
  static const emailSubject = 'Urdu Book Studio web access';
  static const storageKey = 'urdu_book_studio_web_paid_v1';
  static const unlockCodes = [
    'URDU-WEB-2026',
    'UBS-WEB-UNLOCK',
    'UBS-ADMIN-786',
  ];
  static const admins = [
    WebAdmin(
      email: 'zub165@yahoo.com',
      passwordHash:
          '6ef937c819981c8764d467d258588b94bd7fc9ff64a9ed590ae19609647e9c3a',
    ),
    WebAdmin(
      email: 'admin',
      passwordHash:
          'f138f07253dd1e82e4cf1ee90788004d0c7c7a7b3cb7207379d8468c1ab3d4f8',
    ),
  ];
}

class WebPaywallGate extends StatefulWidget {
  const WebPaywallGate({super.key, required this.child});

  final Widget child;

  @override
  State<WebPaywallGate> createState() => _WebPaywallGateState();
}

class _WebPaywallGateState extends State<WebPaywallGate> {
  bool? _unlocked;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final reset = kIsWeb &&
        (Uri.base.queryParameters['lock'] == '1' ||
            Uri.base.queryParameters['reset'] == '1');
    if (!mounted) return;
    setState(() {
      _unlocked =
          !reset && (prefs.getBool(WebPaywallConfig.storageKey) ?? false);
    });
  }

  Future<void> _unlock() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(WebPaywallConfig.storageKey, true);
    if (!mounted) return;
    setState(() => _unlocked = true);
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _unlocked;
    if (unlocked == null) {
      return const Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              LinearProgressIndicator(minHeight: 3),
              Expanded(
                child: Center(
                  child: Text('Opening ${WebPaywallConfig.appName}…'),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (unlocked) return widget.child;
    return WebPaywallScreen(onUnlocked: _unlock);
  }
}

class WebPaywallScreen extends StatefulWidget {
  const WebPaywallScreen({
    super.key,
    required this.onUnlocked,
    this.admins = WebPaywallConfig.admins,
  });

  final Future<void> Function() onUnlocked;
  final List<WebAdmin> admins;

  @override
  State<WebPaywallScreen> createState() => _WebPaywallScreenState();
}

class _WebPaywallScreenState extends State<WebPaywallScreen> {
  final _code = TextEditingController();
  final _adminEmail = TextEditingController();
  final _adminPassword = TextEditingController();
  String? _message;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _adminEmail.dispose();
    _adminPassword.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final uri = Uri.parse(WebPaywallConfig.paypalMeUrl);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        setState(() => _message = 'Could not open PayPal. Use the link below.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _message = 'Could not open PayPal. Use the link below.');
      }
    }
  }

  Future<void> _emailReceipt() async {
    final uri = Uri(
      scheme: 'mailto',
      path: WebPaywallConfig.contactEmail,
      queryParameters: {'subject': WebPaywallConfig.emailSubject},
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        setState(() => _message =
            'Email ${WebPaywallConfig.contactEmail} with your receipt.');
      }
    }
  }

  Future<void> _unlock() async {
    final value = _code.text.trim();
    if (!WebPaywallConfig.unlockCodes.contains(value)) {
      setState(() => _message = 'Invalid unlock code.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    await widget.onUnlocked();
  }

  Future<void> _adminUnlock() async {
    final email = _adminEmail.text.trim().toLowerCase();
    final password = _adminPassword.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _message = 'Enter admin email and password.');
      return;
    }
    final hash = sha256.convert(utf8.encode(password)).toString();
    final ok = widget.admins.any(
      (admin) =>
          admin.email.toLowerCase() == email && admin.passwordHash == hash,
    );
    if (!ok) {
      setState(() => _message = 'Admin sign-in failed.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    await widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.lock_outline, size: 48, color: scheme.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Unlock ${WebPaywallConfig.appName} Web',
                        textAlign: TextAlign.center,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pay once to unlock the full book writing studio in this browser.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          WebPaywallConfig.priceLabel,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _step('1', 'Pay with PayPal.Me using the button below.'),
                      _step('2',
                          'Email your receipt to ${WebPaywallConfig.contactEmail} (subject: ${WebPaywallConfig.emailSubject}).'),
                      _step('3',
                          'Enter the unlock code you receive, or use admin sign-in below.'),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: _pay,
                        icon: const Icon(Icons.payment),
                        label: const Text('Pay with PayPal'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _emailReceipt,
                        icon: const Icon(Icons.email_outlined),
                        label: const Text('Email my receipt'),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _code,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [],
                        decoration: const InputDecoration(
                          labelText: 'Unlock code',
                          hintText: 'Paste unlock code',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _unlock(),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _busy ? null : _unlock,
                        child: _busy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Unlock web app'),
                      ),
                      const SizedBox(height: 20),
                      const Divider(height: 1),
                      const SizedBox(height: 16),
                      Text(
                        'Admin login',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, color: scheme.primary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Owner access does not require payment.',
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _adminEmail,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Admin email',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _adminPassword,
                        obscureText: true,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        decoration: const InputDecoration(
                          labelText: 'Admin password',
                          border: OutlineInputBorder(),
                        ),
                        onSubmitted: (_) => _adminUnlock(),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _adminUnlock,
                        icon: const Icon(Icons.admin_panel_settings_outlined),
                        label: const Text('Admin unlock'),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.error),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SelectableText(
                        'PayPal link: ${WebPaywallConfig.paypalMeUrl}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(String number, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
                radius: 12,
                child: Text(number, style: const TextStyle(fontSize: 12))),
            const SizedBox(width: 12),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
