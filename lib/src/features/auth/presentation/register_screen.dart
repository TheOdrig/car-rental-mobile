import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_widgets.dart';
import 'package:car_rental_mobile/src/shared/presentation/app_text_field.dart';
import 'package:car_rental_mobile/src/shared/presentation/notice_banner.dart';
import 'package:flutter/material.dart';

enum RegisterStatus { idle, submitting, conflict, failure }

@immutable
class RegisterFormData {
  const RegisterFormData({
    required this.username,
    required this.email,
    required this.password,
    this.firstName,
    this.lastName,
  });

  final String username;
  final String email;
  final String password;
  final String? firstName;
  final String? lastName;
}

@immutable
class RegisterViewState {
  const RegisterViewState({
    this.status = RegisterStatus.idle,
    this.usernameError,
    this.emailError,
    this.passwordError,
  });

  final RegisterStatus status;
  final String? usernameError;
  final String? emailError;
  final String? passwordError;

  bool get submitting => status == RegisterStatus.submitting;

  String? get bannerMessage => switch (status) {
    RegisterStatus.conflict => AuthCopy.userAlreadyExists,
    RegisterStatus.failure => AuthCopy.registerFailed,
    RegisterStatus.idle || RegisterStatus.submitting => null,
  };
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.state,
    required this.onSubmit,
    required this.onLogin,
    this.onDismissError,
    this.initial,
    super.key,
  });

  final RegisterViewState state;
  final ValueChanged<RegisterFormData> onSubmit;
  final VoidCallback onLogin;
  final VoidCallback? onDismissError;
  final RegisterFormData? initial;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _password;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _firstName = TextEditingController(text: initial?.firstName);
    _lastName = TextEditingController(text: initial?.lastName);
    _username = TextEditingController(text: initial?.username);
    _email = TextEditingController(text: initial?.email);
    _password = TextEditingController(text: initial?.password);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  void _submit() {
    widget.onSubmit(
      RegisterFormData(
        username: _username.text,
        email: _email.text,
        password: _password.text,
        firstName: _optional(_firstName),
        lastName: _optional(_lastName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final banner = state.bannerMessage;
    final enabled = !state.submitting;
    return AuthLayout(
      title: AuthCopy.registerTitle,
      subtitle: AuthCopy.registerSubtitle,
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                label: AuthCopy.firstNameLabel,
                controller: _firstName,
                hint: AuthCopy.firstNamePlaceholder,
                enabled: enabled,
                autofillHints: const [AutofillHints.givenName],
                textInputAction: TextInputAction.next,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: AppTextField(
                label: AuthCopy.lastNameLabel,
                controller: _lastName,
                hint: AuthCopy.lastNamePlaceholder,
                enabled: enabled,
                autofillHints: const [AutofillHints.familyName],
                textInputAction: TextInputAction.next,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AppTextField(
          label: AuthCopy.usernameLabel,
          controller: _username,
          hint: AuthCopy.usernamePlaceholder,
          errorText: state.usernameError,
          required: true,
          enabled: enabled,
          autofillHints: const [AutofillHints.newUsername],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 20),
        AppTextField(
          label: AuthCopy.emailLabel,
          controller: _email,
          hint: AuthCopy.emailPlaceholder,
          errorText: state.emailError,
          required: true,
          enabled: enabled,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 20),
        AppTextField(
          label: AuthCopy.passwordLabel,
          controller: _password,
          hint: AuthCopy.registerPasswordPlaceholder,
          errorText: state.passwordError,
          required: true,
          enabled: enabled,
          obscure: _obscure,
          onToggleObscure: () => setState(() => _obscure = !_obscure),
          autofillHints: const [AutofillHints.newPassword],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 24),
        AuthSubmitButton(
          label: AuthCopy.registerButton,
          busyLabel: AuthCopy.registerSubmitting,
          busy: state.submitting,
          onPressed: _submit,
        ),
        const SizedBox(height: 24),
        AuthSwitchPrompt(
          prompt: AuthCopy.haveAccount,
          action: AuthCopy.loginLink,
          onPressed: widget.onLogin,
        ),
      ],
    );
  }
}
