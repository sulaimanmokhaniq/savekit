import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/l10n.dart';
import '../../core/settings/app_settings.dart';
import '../../core/theme/app_theme.dart';
import 'calculator_screen.dart';

/// Turns calculator mode on. The first time, a secret code is chosen; after
/// that the code chosen before is used. With [hideNow] the calculator shows
/// straight away; otherwise the app stays open until it is next left.
/// Returns whether it is on.
Future<bool> turnOnCalculatorMode(
  BuildContext context,
  WidgetRef ref, {
  required bool hideNow,
}) async {
  final settings = ref.read(settingsControllerProvider.notifier);
  final hasCode = ref.read(settingsControllerProvider).disguiseCode != null;
  if (hasCode) {
    settings.setDisguiseOn(true);
  } else {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const DisguiseCodeDialog(),
    );
    if (code == null) return false;
    settings.setDisguise(code);
  }
  final unlocked = ref.read(disguiseUnlockedProvider.notifier);
  if (hideNow) {
    unlocked.lock();
  } else {
    unlocked.unlock();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Calculator mode is on. On the home screen SaveKit is now a '
              'calculator; it can take a few seconds to change.',
            ),
          ),
        ),
      );
    }
  }
  return true;
}

/// Turns calculator mode off after asking; the secret code is kept for the
/// next time.
Future<void> turnOffCalculatorMode(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('Turn off calculator mode?')),
      content: Text(
        tr(
          'The calculator goes and SaveKit’s own icon comes back. Your secret '
          'code is kept for next time.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(tr('Cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(tr('Turn off')),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    ref.read(settingsControllerProvider.notifier).setDisguiseOn(false);
  }
}

/// Chooses a new secret code.
Future<void> changeSecretCode(BuildContext context, WidgetRef ref) async {
  final code = await showDialog<String>(
    context: context,
    builder: (_) => const DisguiseCodeDialog(),
  );
  if (code == null || !context.mounted) return;
  ref.read(settingsControllerProvider.notifier).setDisguiseCode(code);
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(tr('Secret code changed.'))));
}

/// A button that turns calculator mode on (hiding the app at once) or off.
class CalculatorModeButton extends ConsumerWidget {
  const CalculatorModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(
      settingsControllerProvider.select((settings) => settings.disguised),
    );
    return IconButton(
      onPressed: () => on
          ? turnOffCalculatorMode(context, ref)
          : turnOnCalculatorMode(context, ref, hideNow: true),
      tooltip: on ? tr('Turn off calculator mode') : tr('Hide as a calculator'),
      icon: Icon(
        on ? Icons.calculate_rounded : Icons.calculate_outlined,
        color: on ? AppColors.accent : null,
      ),
    );
  }
}

/// Chooses the calculator's secret code: 4 to 8 digits, typed twice.
class DisguiseCodeDialog extends StatefulWidget {
  const DisguiseCodeDialog({super.key});

  @override
  State<DisguiseCodeDialog> createState() => _DisguiseCodeDialogState();
}

class _DisguiseCodeDialogState extends State<DisguiseCodeDialog> {
  final _code = TextEditingController();
  final _again = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _code.dispose();
    _again.dispose();
    super.dispose();
  }

  void _done() {
    final code = _code.text.trim();
    if (!RegExp(r'^\d{4,8}$').hasMatch(code)) {
      setState(() => _problem = tr('Use 4 to 8 digits.'));
    } else if (_again.text.trim() != code) {
      setState(() => _problem = tr('The two codes are not the same.'));
    } else {
      Navigator.of(context).pop(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration field(String hint) =>
        InputDecoration(hintText: hint, counterText: '');
    return AlertDialog(
      title: Text(tr('Choose a secret code')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr(
              'To open SaveKit, type this code on the calculator and press =. '
              'If you forget it, hold = to use your fingerprint or screen lock '
              'instead.',
            ),
            style: TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: field(tr('Secret code')),
          ),
          TextField(
            controller: _again,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 8,
            decoration: field(tr('Type it again')),
            onSubmitted: (_) => _done(),
          ),
          if (_problem != null) ...[
            const SizedBox(height: 8),
            Text(_problem!, style: TextStyle(color: AppColors.danger)),
          ],
          const SizedBox(height: 8),
          Text(
            tr(
              'Notifications and the phone’s app list still say SaveKit, and '
              'links cannot be shared to it while it is a calculator.',
            ),
            style: TextStyle(color: AppColors.textMuted, fontSize: 12.5),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Cancel')),
        ),
        TextButton(onPressed: _done, child: Text(tr('Turn on'))),
      ],
    );
  }
}
