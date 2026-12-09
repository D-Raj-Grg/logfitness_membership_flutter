// "Forgot your PIN?" (pin-reset spec 2026-12-09): a bottom sheet over the
// login screen. The member types a card number or phone, the app asks the
// `pin-reset` function, and the sheet swaps its form for what happens next.
//
// The answer never says whether the card or phone belongs to a member: the
// sms copy is conditional ("If this matches a member ...") and the desk copy
// promises only that the desk has the request.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:logfitness_membership_flutter/app/brand.dart';
import 'package:logfitness_membership_flutter/data/auth/pin_reset_repository.dart';
import 'package:logfitness_membership_flutter/features/auth/login_screen.dart'
    show isPlausibleIdentifier, kPhoneDigits;
import 'package:logfitness_membership_flutter/l10n/app_localizations.dart';

const Key forgotPinFieldKey = Key('forgot-pin-identifier');
const Key forgotPinSubmitKey = Key('forgot-pin-submit');
const Key forgotPinErrorKey = Key('forgot-pin-error');
const Key forgotPinBackKey = Key('forgot-pin-back');

/// Opens the sheet. [initialIdentifier] is whatever the member already typed
/// on the login screen, so they rarely type it twice.
Future<void> showForgotPinSheet(
  BuildContext context, {
  String initialIdentifier = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (BuildContext context) =>
        _ForgotPinSheet(initialIdentifier: initialIdentifier),
  );
}

/// What the form shows under the field after a request that did not go
/// through.
enum _SendError { rateLimited, failed }

class _ForgotPinSheet extends ConsumerStatefulWidget {
  const _ForgotPinSheet({required this.initialIdentifier});

  final String initialIdentifier;

  @override
  ConsumerState<_ForgotPinSheet> createState() => _ForgotPinSheetState();
}

class _ForgotPinSheetState extends ConsumerState<_ForgotPinSheet> {
  late final TextEditingController _identifier = TextEditingController(
    text: widget.initialIdentifier.replaceAll(RegExp('[^0-9]'), ''),
  );

  bool _busy = false;
  bool _showInvalid = false;
  _SendError? _error;
  PinResetMode? _sent;

  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    if (_showInvalid || _error != null) {
      setState(() {
        _showInvalid = false;
        _error = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_busy) {
      return;
    }
    final String identifier = _identifier.text.trim();
    if (!isPlausibleIdentifier(identifier)) {
      setState(() {
        _showInvalid = true;
        _error = null;
      });
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _showInvalid = false;
      _error = null;
    });

    final PinResetResult result = await ref
        .read(pinResetRepositoryProvider)
        .request(identifier: identifier);

    if (!mounted) {
      return;
    }
    setState(() {
      _busy = false;
      switch (result) {
        case PinResetSent(:final PinResetMode mode):
          _sent = mode;
        case PinResetRateLimited():
          _error = _SendError.rateLimited;
        case PinResetFailed():
          _error = _SendError.failed;
      }
    });
    if (_error != null) {
      await HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final PinResetMode? sent = _sent;
    return Padding(
      // Keeps the field and the button above the keyboard.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Brand.gutter,
          Brand.spaceSm,
          Brand.gutter,
          Brand.spaceLg,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AnimatedSwitcher(
              duration: still ? Duration.zero : Brand.motionBase,
              switchInCurve: Brand.motionCurve,
              switchOutCurve: Brand.motionCurve,
              child: sent == null ? _buildForm(context) : _SentView(mode: sent),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool still = MediaQuery.disableAnimationsOf(context);
    final _SendError? error = _error;

    return Column(
      key: const ValueKey<String>('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.pinResetTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: Brand.spaceSm),
        Text(
          l10n.pinResetBody,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Brand.spaceMd),
        TextField(
          key: forgotPinFieldKey,
          controller: _identifier,
          enabled: !_busy,
          autofocus: widget.initialIdentifier.isEmpty,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.send,
          autocorrect: false,
          enableSuggestions: false,
          autofillHints: const <String>[],
          enableIMEPersonalizedLearning: false,
          maxLength: kPhoneDigits,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: _onChanged,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            hintText: l10n.authIdentifierLabel,
            errorText: _showInvalid ? l10n.authIdentifierInvalid : null,
            errorMaxLines: 3,
            counterText: '',
          ),
        ),
        AnimatedSize(
          duration: still ? Duration.zero : Brand.motionBase,
          curve: Brand.motionCurve,
          alignment: Alignment.topCenter,
          child: error == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: Brand.spaceMd),
                  child: _ErrorNote(
                    message: switch (error) {
                      _SendError.rateLimited => l10n.pinResetRateLimited,
                      _SendError.failed => l10n.pinResetFailed,
                    },
                  ),
                ),
        ),
        const SizedBox(height: Brand.spaceLg),
        SizedBox(
          height: Brand.buttonHeight,
          child: FilledButton(
            key: forgotPinSubmitKey,
            onPressed: _busy ? null : _submit,
            child: _busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  )
                : Text(l10n.pinResetSubmit),
          ),
        ),
      ],
    );
  }
}

/// The form's replacement once the request is in.
class _SentView extends StatelessWidget {
  const _SentView({required this.mode});

  final PinResetMode mode;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool sms = mode == PinResetMode.sms;

    return Semantics(
      key: const ValueKey<String>('sent'),
      liveRegion: true,
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          const SizedBox(height: Brand.spaceSm),
          Center(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                sms ? Icons.sms_outlined : Icons.support_agent_outlined,
                size: 32,
                color: scheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: Brand.spaceMd),
          Text(
            sms ? l10n.pinResetSentSmsTitle : l10n.pinResetSentDeskTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: Brand.spaceSm),
          Text(
            sms ? l10n.pinResetSentSmsBody : l10n.pinResetSentDeskBody,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (sms) ...<Widget>[
            const SizedBox(height: Brand.spaceMd),
            Text(
              l10n.pinResetNoSms,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: Brand.spaceLg),
          SizedBox(
            height: Brand.buttonHeight,
            child: FilledButton(
              key: forgotPinBackKey,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.pinResetBack),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorNote extends StatelessWidget {
  const _ErrorNote({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme s = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        key: forgotPinErrorKey,
        padding: const EdgeInsets.all(Brand.spaceMd - 2),
        decoration: BoxDecoration(
          color: s.errorContainer,
          borderRadius: BorderRadius.circular(Brand.radiusMedium),
          border: Border.all(color: s.error),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(Icons.error_outline, color: s.onErrorContainer, size: 20),
            const SizedBox(width: Brand.spaceSm),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: s.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
