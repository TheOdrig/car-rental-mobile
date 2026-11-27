import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_issue_text.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:car_rental_mobile/src/shared/theme/app_tokens.dart';
import 'package:flutter/material.dart';

enum ForgotPasswordStatus { idle, submitting, sent, rateLimited, failure }

@immutable
class ForgotPasswordViewState {
  const ForgotPasswordViewState({
    this.status = ForgotPasswordStatus.idle,
    this.emailError,
    this.sentTo,
    this.retryAfterSeconds,
  });

  final ForgotPasswordStatus status;
  final String? emailError;
  final String? sentTo;
  final int? retryAfterSeconds;

  bool get submitting => status == ForgotPasswordStatus.submitting;

  String? get bannerMessage => switch (status) {
    ForgotPasswordStatus.rateLimited => AuthCopy.rateLimited(retryAfterSeconds),
    ForgotPasswordStatus.failure => AuthCopy.resetEmailFailed,
    ForgotPasswordStatus.idle ||
    ForgotPasswordStatus.submitting ||
    ForgotPasswordStatus.sent => null,
  };
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    required this.state,
    required this.onSubmit,
    required this.onSendAnother,
    required this.onBackToLogin,
    this.onDismissError,
    this.initialEmail = '',
    super.key,
  });

  final ForgotPasswordViewState state;
  final ValueChanged<String> onSubmit;
  final VoidCallback onSendAnother;
  final VoidCallback onBackToLogin;
  final VoidCallback? onDismissError;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  bool _submitted = false;

  void _submit() {
    setState(() => _submitted = true);
    widget.onSubmit(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final sent = state.status == ForgotPasswordStatus.sent;
    final banner = state.bannerMessage;
    return AuthLayout(
      title: AuthCopy.forgotTitle,
      subtitle: AuthCopy.forgotSubtitle,
      children: [
        if (sent)
          _SentConfirmation(
            email: state.sentTo ?? _email.text,
            onSendAnother: widget.onSendAnother,
          )
        else ...[
          if (banner != null) ...[
            NoticeBanner.error(
              message: banner,
              layout: NoticeLayout.bar,
              onDismiss: widget.onDismissError,
              dismissLabel: AuthCopy.dismissError,
            ),
            const SizedBox(height: 20),
          ],
          AppTextField(
            label: AuthCopy.emailLabel,
            controller: _email,
            hint: AuthCopy.emailPlaceholder,
            errorText: state.emailError,
            live: _submitted,
            liveError: (text) =>
                issueText(validateEmail(text.trim()), IssueField.email),
            enabled: !state.submitting,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.done,
            leadingIcon: Icons.mail_outline,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 20),
          AuthSubmitButton(
            label: AuthCopy.sendResetLink,
            busyLabel: AuthCopy.sending,
            busy: state.submitting,
            onPressed: _submit,
          ),
        ],
        const SizedBox(height: 24),
        AuthSwitchPrompt(
          prompt: AuthCopy.rememberPassword,
          action: AuthCopy.backToLogin,
          onPressed: widget.onBackToLogin,
        ),
      ],
    );
  }
}

class _SentConfirmation extends StatelessWidget {
  const _SentConfirmation({required this.email, required this.onSendAnother});

  final String email;
  final VoidCallback onSendAnother;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppTokens>()!;
    final color = tokens.successSubtleForeground;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.successSubtle,
              borderRadius: BorderRadius.circular(tokens.radiusLg),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline, size: 48, color: color),
                  const SizedBox(height: 16),
                  Text(
                    AuthCopy.checkYourEmail,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: color,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      text: '${AuthCopy.resetLinkSentTo} ',
                      children: [
                        TextSpan(
                          text: email,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: color, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AuthCopy.linkExpiry,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: color, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton(
          onPressed: onSendAnother,
          child: const Text(AuthCopy.sendAnotherLink),
        ),
        const SizedBox(height: 16),
        const _BrowserNote(),
      ],
    );
  }
}

class _BrowserNote extends StatelessWidget {
  const _BrowserNote();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      AuthProposedCopy.resetInBrowserNote,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
