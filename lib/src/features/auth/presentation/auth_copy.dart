abstract final class AuthCopy {
  static const appName = 'Car Rental';
  static const dismissError = 'Dismiss error';
  static const showPassword = 'Show password';
  static const hidePassword = 'Hide password';
  static const passwordLabel = 'Password';
  static const emailLabel = 'Email Address';
  static const emailPlaceholder = 'name@example.com';

  static const loginTitle = 'Welcome Back';
  static const loginSubtitle =
      'Log in to manage your rentals and your account.';
  static const loginUsernameLabel = 'Email or Username';
  static const loginPasswordPlaceholder = 'Enter your password';
  static const forgotPasswordLink = 'Forgot Password?';
  static const loginButton = 'Log In';
  static const loginSubmitting = 'Signing in...';
  static const noAccount = "Don't have an account?";
  static const createAccountLink = 'Create Account';
  static const invalidCredentials = 'Invalid credentials. Please try again.';

  static const registerTitle = 'Create your account';
  static const registerSubtitle =
      'You need an account to request rentals, pay and follow their status.';
  static const firstNameLabel = 'First Name';
  static const firstNamePlaceholder = 'John';
  static const lastNameLabel = 'Last Name';
  static const lastNamePlaceholder = 'Doe';
  static const usernameLabel = 'Username';
  static const usernamePlaceholder = 'e.g. johndoe';
  static const registerPasswordPlaceholder = 'Create a strong password';
  static const registerButton = 'Create Account';
  static const registerSubmitting = 'Creating account...';
  static const haveAccount = 'Already have an account?';
  static const loginLink = 'Log In';
  static const usernameRequired = 'Username is required';
  static const usernameTooShort = 'Username must be at least 3 characters';
  static const emailRequired = 'Email is required';
  static const emailInvalid = 'Please enter a valid email address';
  static const passwordRequired = 'Password is required';
  static const passwordTooShort = 'Password must be at least 8 characters';
  static const userAlreadyExists =
      'An account with these details already exists. '
      'Sign in instead, or use a different email or username.';
  static const registerFailed = 'Registration failed. Please try again.';

  static const forgotTitle = 'Forgot Password?';
  static const forgotSubtitle =
      "No worries! Enter your email and we'll send you a reset link.";
  static const sendResetLink = 'Send Reset Link';
  static const sending = 'Sending...';
  static const rememberPassword = 'Remember your password?';
  static const backToLogin = 'Back to login';
  static const checkYourEmail = 'Check your email';
  static const resetLinkSentTo = "We've sent a password reset link to";
  static const linkExpiry = 'The link will expire in 1 hour';
  static const sendAnotherLink = 'Send another link';
  static const resetEmailFailed = 'Failed to send reset email';

  static String rateLimited(int? retryAfterSeconds) {
    if (retryAfterSeconds == null || retryAfterSeconds <= 0) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (retryAfterSeconds < 60) {
      final unit = retryAfterSeconds == 1 ? 'second' : 'seconds';
      return 'Too many attempts. Please try again in '
          '$retryAfterSeconds $unit.';
    }
    final minutes = (retryAfterSeconds / 60).ceil();
    final unit = minutes == 1 ? 'minute' : 'minutes';
    return 'Too many attempts. Please try again in $minutes $unit.';
  }
}

abstract final class AuthProposedCopy {
  static const loginFailure =
      'Something went wrong. Check your connection and try again.';
  static const resetInBrowserNote =
      'Open the link in the email to finish resetting your password in your '
      'browser.';
}
