import 'package:car_rental_mobile/src/features/auth/application/field_issue.dart';
import 'package:car_rental_mobile/src/features/auth/presentation/auth_copy.dart';

enum IssueField { username, email, password }

String? issueText(FieldIssue? issue, IssueField field) {
  if (issue == null) return null;
  return switch (issue.kind) {
    FieldIssueKind.server => issue.message,
    FieldIssueKind.invalidEmail => AuthCopy.emailInvalid,
    FieldIssueKind.required => switch (field) {
      IssueField.username => AuthCopy.usernameRequired,
      IssueField.email => AuthCopy.emailRequired,
      IssueField.password => AuthCopy.passwordRequired,
    },
    FieldIssueKind.tooShort => switch (field) {
      IssueField.password => AuthCopy.passwordTooShort,
      IssueField.username || IssueField.email => AuthCopy.usernameTooShort,
    },
  };
}
