import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_issue_text.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:flutter/material.dart';

enum LoginStatus { idle, submitting, invalidCredentials, rateLimited, failure }

@immutable
class LoginViewState {
  const LoginViewState({
    this.status = LoginStatus.idle,
    this.retryAfterSeconds,
    this.usernameError,
    this.passwordError,
  });

  final LoginStatus status;
  final int? retryAfterSeconds;
  final String? usernameError;
  final String? passwordError;

  bool get submitting => status == LoginStatus.submitting;

  String? get bannerMessage => switch (status) {
    LoginStatus.invalidCredentials => AuthCopy.invalidCredentials,
    LoginStatus.rateLimited => AuthCopy.rateLimited(retryAfterSeconds),
    LoginStatus.failure => AuthProposedCopy.loginFailure,
    LoginStatus.idle || LoginStatus.submitting => null,
  };
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.state,
    required this.onSubmit,
    required this.onForgotPassword,
    required this.onCreateAccount,
    this.onDismissError,
    this.initialUsername = '',
    this.initialPassword = '',
    super.key,
  });

  final LoginViewState state;
  final void Function(String username, String password) onSubmit;
  final VoidCallback onForgotPassword;
  final VoidCallback onCreateAccount;
  final VoidCallback? onDismissError;
  final String initialUsername;
  final String initialPassword;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _username;
  late final TextEditingController _password;
  bool _obscure = true;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    _username = TextEditingController(text: widget.initialUsername);
    _password = TextEditingController(text: widget.initialPassword);
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _submitted = true);
    widget.onSubmit(_username.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final banner = state.bannerMessage;
    return AuthLayout(
      title: AuthCopy.loginTitle,
      subtitle: AuthCopy.loginSubtitle,
      children: [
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
          label: AuthCopy.loginUsernameLabel,
          controller: _username,
          hint: AuthCopy.emailPlaceholder,
          errorText: state.usernameError,
          live: _submitted,
          liveError: (text) =>
              issueText(validateRequired(text), IssueField.username),
          required: true,
          enabled: !state.submitting,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 20),
        AppTextField(
          label: AuthCopy.passwordLabel,
          controller: _password,
          hint: AuthCopy.loginPasswordPlaceholder,
          errorText: state.passwordError,
          live: _submitted,
          liveError: (text) =>
              issueText(validateRequired(text), IssueField.password),
          required: true,
          enabled: !state.submitting,
          obscure: _obscure,
          onToggleObscure: () => setState(() => _obscure = !_obscure),
          autofillHints: const [AutofillHints.password],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: widget.onForgotPassword,
            child: const Text(AuthCopy.forgotPasswordLink),
          ),
        ),
        const SizedBox(height: 4),
        AuthSubmitButton(
          label: AuthCopy.loginButton,
          busyLabel: AuthCopy.loginSubmitting,
          busy: state.submitting,
          onPressed: _submit,
        ),
        const SizedBox(height: 24),
        AuthSwitchPrompt(
          prompt: AuthCopy.noAccount,
          action: AuthCopy.createAccountLink,
          onPressed: widget.onCreateAccount,
        ),
      ],
    );
  }
}
