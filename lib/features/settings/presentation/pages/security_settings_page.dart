import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

// ── Storage keys ────────────────────────────────────────────────────────────

const _kPinEnabled = 'security_pin_enabled';
const _kPinHash = 'security_pin_hash';
const _kBiometricEnabled = 'security_biometric_enabled';

const _storage = FlutterSecureStorage();

// ── SecurityService ─────────────────────────────────────────────────────────

/// Standalone service that other pages can call to guard access.
/// Returns [true] if the user successfully authenticated (or no lock is set).
class SecurityService {
  const SecurityService._();

  /// Call this before allowing access to a protected page.
  /// Shows PIN / biometric prompt as appropriate and returns whether the user
  /// was authenticated.
  static Future<bool> verifyAccess(BuildContext context) async {
    try {
      final pinEnabledStr = await _storage.read(key: _kPinEnabled);
      final pinEnabled = pinEnabledStr == 'true';

      if (!pinEnabled) return true;

      final biometricEnabledStr = await _storage.read(key: _kBiometricEnabled);
      final biometricEnabled = biometricEnabledStr == 'true';

      if (biometricEnabled) {
        try {
          final auth = LocalAuthentication();
          final canCheck = await auth.canCheckBiometrics;
          if (canCheck) {
            final didAuth = await auth.authenticate(
              localizedReason:
                  'Verify identity to access AltComms settings',
              options: const AuthenticationOptions(biometricOnly: true),
            );
            if (didAuth) return true;
          }
        } catch (_) {
          // Fall through to PIN
        }
      }

      // Fall back to PIN
      if (!context.mounted) return false;
      final verified = await _showVerifyPinDialog(context);
      return verified;
    } catch (_) {
      return false;
    }
  }

  /// Shows a PIN entry dialog and returns whether the entered PIN matches the
  /// stored one. Does NOT show a SnackBar — the caller handles feedback.
  static Future<bool> _showVerifyPinDialog(BuildContext context) async {
    String? enteredPin;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinEntryDialog(
        title: 'Enter PIN',
        onComplete: (pin) {
          enteredPin = pin;
        },
      ),
    );

    if (enteredPin == null) return false;

    try {
      final stored = await _storage.read(key: _kPinHash);
      return stored != null && stored == enteredPin;
    } catch (_) {
      return false;
    }
  }
}

// ── SecuritySettingsPage ────────────────────────────────────────────────────

class SecuritySettingsPage extends ConsumerStatefulWidget {
  const SecuritySettingsPage({super.key});

  @override
  ConsumerState<SecuritySettingsPage> createState() =>
      _SecuritySettingsPageState();
}

class _SecuritySettingsPageState extends ConsumerState<SecuritySettingsPage> {
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final pinEnabledStr = await _storage.read(key: _kPinEnabled);
      final biometricEnabledStr = await _storage.read(key: _kBiometricEnabled);

      bool biometricAvailable = false;
      try {
        biometricAvailable =
            await LocalAuthentication().canCheckBiometrics;
      } catch (_) {
        biometricAvailable = false;
      }

      if (mounted) {
        setState(() {
          _pinEnabled = pinEnabledStr == 'true';
          _biometricEnabled = biometricEnabledStr == 'true';
          _biometricAvailable = biometricAvailable;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── PIN dialog helpers ───────────────────────────────────────────────────

  Future<bool> _showVerifyPinDialog(BuildContext ctx) async {
    String? enteredPin;

    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (_) => _PinEntryDialog(
        title: 'Enter current PIN',
        onComplete: (pin) {
          enteredPin = pin;
        },
      ),
    );

    if (enteredPin == null) return false;

    try {
      final stored = await _storage.read(key: _kPinHash);
      if (stored != null && stored == enteredPin) return true;
    } catch (_) {}

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Incorrect PIN')),
      );
    }
    return false;
  }

  Future<void> _showSetPinDialog(BuildContext ctx,
      {bool requireCurrent = false}) async {
    // If changing PIN, verify current PIN first
    if (requireCurrent) {
      final verified = await _showVerifyPinDialog(ctx);
      if (!verified) return;
    }

    if (!mounted) return;

    String? firstPin;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinEntryDialog(
        title: 'Enter new PIN',
        onComplete: (pin) {
          firstPin = pin;
        },
      ),
    );

    if (firstPin == null || !mounted) return;

    String? confirmPin;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PinEntryDialog(
        title: 'Confirm new PIN',
        onComplete: (pin) {
          confirmPin = pin;
        },
      ),
    );

    if (confirmPin == null || !mounted) return;

    if (firstPin != confirmPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("PINs didn't match")),
      );
      return;
    }

    try {
      await _storage.write(key: _kPinHash, value: firstPin);
      await _storage.write(key: _kPinEnabled, value: 'true');
      if (mounted) {
        setState(() => _pinEnabled = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('PIN set')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save PIN')),
        );
      }
    }
  }

  // ── Toggle handlers ──────────────────────────────────────────────────────

  Future<void> _onPinToggle(bool value) async {
    if (value) {
      await _showSetPinDialog(context, requireCurrent: false);
    } else {
      final verified = await _showVerifyPinDialog(context);
      if (!verified || !mounted) return;
      try {
        await _storage.delete(key: _kPinHash);
        await _storage.write(key: _kPinEnabled, value: 'false');
        await _storage.write(key: _kBiometricEnabled, value: 'false');
        if (mounted) {
          setState(() {
            _pinEnabled = false;
            _biometricEnabled = false;
          });
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to update settings')),
          );
        }
      }
    }
  }

  Future<void> _onBiometricToggle(bool value) async {
    try {
      await _storage.write(
        key: _kBiometricEnabled,
        value: value.toString(),
      );
      if (mounted) setState(() => _biometricEnabled = value);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update biometric setting')),
        );
      }
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                // ── Settings Lock section ──────────────────────────────────
                _SectionHeader(
                  title: 'Settings Lock',
                  textTheme: textTheme,
                  colorScheme: colorScheme,
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.lock_rounded),
                  title: const Text('Require PIN to access Settings'),
                  value: _pinEnabled,
                  onChanged: _onPinToggle,
                ),
                if (_pinEnabled)
                  ListTile(
                    leading: const Icon(Icons.pin_rounded),
                    title: const Text('Change PIN'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        _showSetPinDialog(context, requireCurrent: true),
                  ),

                const Divider(),

                // ── Biometric section ──────────────────────────────────────
                if (_biometricAvailable) ...[
                  _SectionHeader(
                    title: 'Biometric',
                    textTheme: textTheme,
                    colorScheme: colorScheme,
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.fingerprint_rounded),
                    title: const Text('Use fingerprint / face to unlock'),
                    subtitle: !_pinEnabled
                        ? const Text('Enable PIN lock first')
                        : null,
                    value: _biometricEnabled,
                    onChanged: _pinEnabled ? _onBiometricToggle : null,
                  ),
                  const Divider(),
                ],

                // ── About section ──────────────────────────────────────────
                _SectionHeader(
                  title: 'About',
                  textTheme: textTheme,
                  colorScheme: colorScheme,
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text(
                    'AltComms stores all data locally on this device. '
                    'PIN lock prevents accidental changes to settings.',
                  ),
                  titleTextStyle: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
    );
  }
}

// ── Section header ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final TextTheme textTheme;
  final ColorScheme colorScheme;

  const _SectionHeader({
    required this.title,
    required this.textTheme,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: textTheme.labelLarge?.copyWith(
          color: colorScheme.primary,
        ),
      ),
    );
  }
}

// ── PIN Entry Dialog ─────────────────────────────────────────────────────────

/// A custom PIN entry dialog with a 4-dot display and a digit-pad grid.
/// No TextFields — purely tap-based input.
class _PinEntryDialog extends StatefulWidget {
  final String title;
  final void Function(String pin) onComplete;

  const _PinEntryDialog({
    required this.title,
    required this.onComplete,
  });

  @override
  State<_PinEntryDialog> createState() => _PinEntryDialogState();
}

class _PinEntryDialogState extends State<_PinEntryDialog> {
  final List<String> _digits = [];

  void _onDigit(String digit) {
    if (_digits.length >= 4) return;
    setState(() => _digits.add(digit));
    if (_digits.length == 4) {
      final pin = _digits.join();
      // Pop first, then call back — so the parent can show another dialog
      // without the previous one still on the navigator stack.
      Navigator.of(context).pop();
      widget.onComplete(pin);
    }
  }

  void _onBackspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits.removeLast());
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      title: Text(widget.title, textAlign: TextAlign.center),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      content: SizedBox(
        width: 280,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── 4 dot indicators ────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _digits.length;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHighest,
                      border: Border.all(
                        color: colorScheme.outline,
                        width: 1.5,
                      ),
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 24),

            // ── Digit pad ───────────────────────────────────────────────
            // Rows: 1 2 3 / 4 5 6 / 7 8 9 / ← 0 (empty)
            _DigitRow(
              items: const ['1', '2', '3'],
              onDigit: _onDigit,
              colorScheme: colorScheme,
            ),
            _DigitRow(
              items: const ['4', '5', '6'],
              onDigit: _onDigit,
              colorScheme: colorScheme,
            ),
            _DigitRow(
              items: const ['7', '8', '9'],
              onDigit: _onDigit,
              colorScheme: colorScheme,
            ),
            Row(
              children: [
                // Backspace
                Expanded(
                  child: _PadKey(
                    colorScheme: colorScheme,
                    onTap: _onBackspace,
                    child: const Icon(Icons.backspace_outlined, size: 22),
                  ),
                ),
                Expanded(
                  child: _PadKey(
                    colorScheme: colorScheme,
                    onTap: () => _onDigit('0'),
                    child: Text(
                      '0',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
                // Empty placeholder to balance layout
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _DigitRow extends StatelessWidget {
  final List<String> items;
  final void Function(String) onDigit;
  final ColorScheme colorScheme;

  const _DigitRow({
    required this.items,
    required this.onDigit,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: items
          .map(
            (d) => Expanded(
              child: _PadKey(
                colorScheme: colorScheme,
                child: Text(
                  d,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                onTap: () => onDigit(d),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _PadKey extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _PadKey({
    required this.child,
    required this.onTap,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
