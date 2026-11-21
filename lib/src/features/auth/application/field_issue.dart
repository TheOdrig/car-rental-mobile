enum FieldIssueKind { required, tooShort, invalidEmail, server }

final class FieldIssue {
  const FieldIssue(this.kind, [this.message]);

  const FieldIssue.required() : this(FieldIssueKind.required);

  const FieldIssue.tooShort() : this(FieldIssueKind.tooShort);

  const FieldIssue.invalidEmail() : this(FieldIssueKind.invalidEmail);

  const FieldIssue.server(String message)
    : this(FieldIssueKind.server, message);

  final FieldIssueKind kind;
  final String? message;
}

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

FieldIssue? validateRequired(String value) {
  return value.trim().isEmpty ? const FieldIssue.required() : null;
}

FieldIssue? validateUsername(String value) {
  if (value.trim().isEmpty) return const FieldIssue.required();
  if (value.trim().length < 3) return const FieldIssue.tooShort();
  return null;
}

FieldIssue? validateEmail(String value) {
  final text = value.trim();
  if (text.isEmpty) return const FieldIssue.required();
  if (!_emailPattern.hasMatch(text)) return const FieldIssue.invalidEmail();
  return null;
}

FieldIssue? validateNewPassword(String value) {
  if (value.isEmpty) return const FieldIssue.required();
  if (value.length < 8) return const FieldIssue.tooShort();
  return null;
}
