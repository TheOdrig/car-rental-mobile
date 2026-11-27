abstract final class ProfileCopy {
  static const accountTitle = 'Account';
  static const logOut = 'Log out';
  static const personalInfo = 'Personal Info';
  static const security = 'Security';
  static const myDamages = 'My Damages';

  static const noEmail = 'No email';
  static const userFallback = 'User';
  static String handle(String username) => '@$username';

  static const profileTitle = 'Profile Settings';
  static const loadErrorTitle = 'Error loading profile';
  static const loadErrorFallback =
      'Failed to load profile data. Please try again.';
  static const tryAgain = 'Try Again';
  static const unexpectedError = 'An unexpected error occurred';

  static const profilePicture = 'Profile picture';
  static const changePicture = 'Change profile picture';
  static const removePhoto = 'Remove Photo';
  static const removePhotoTitle = 'Remove profile photo?';
  static const removePhotoMessage =
      'Your photo will be removed from your account.';
  static const removePhotoCancel = 'Cancel';
  static const removePhotoConfirm = 'Remove';
  static const discardTitle = 'Discard changes?';
  static const discardMessage = 'Your unsaved changes will be lost.';
  static const discardKeep = 'Keep editing';
  static const discardConfirm = 'Discard';

  static const personalInformation = 'Personal Information';
  static const firstNameLabel = 'First Name';
  static const lastNameLabel = 'Last Name';
  static const emailLabel = 'Email';
  static const emailHint = 'Email cannot be changed';
  static const verified = 'Verified';
  static const notVerified = 'Not verified';
  static const phoneLabel = 'Phone Number';
  static const phonePlaceholder = '+1234567890';
  static const phoneHint =
      'Use international format with 7 to 15 digits (e.g., +1234567890)';
  static const saveChanges = 'Save Changes';

  static const firstNameTooLong = 'First name must be at most 50 characters';
  static const lastNameTooLong = 'Last name must be at most 50 characters';
  static const phoneInvalid =
      'Invalid phone number format (7 to 15 digits, optional leading +, e.g. '
      '+1234567890)';

  static const updateSuccess = 'Profile updated successfully';
  static const updateError = 'Failed to update profile';
  static const avatarUploadSuccess = 'Avatar uploaded successfully';
  static const avatarUploadError = 'Failed to upload avatar';
  static const avatarStoreFallback =
      'The picture could not be stored. Please try again later.';
  static const avatarDeleteSuccess = 'Avatar deleted successfully';
  static const avatarDeleteError = 'Failed to delete avatar';
  static const avatarInvalidType =
      'Please upload a valid image file (JPEG, PNG, GIF, or WebP)';
  static const avatarTooLarge = 'File size must be less than 5MB';

  static const passwordTitle = 'Change Password';
  static const passwordDescription =
      'Update your password to keep your account secure';
  static const currentPasswordLabel = 'Current Password';
  static const newPasswordLabel = 'New Password';
  static const confirmPasswordLabel = 'Confirm New Password';
  static const passwordHint = 'Password must be at least 8 characters long';
  static const updatePassword = 'Update Password';

  static const currentPasswordRequired = 'Current password is required';
  static const newPasswordTooShort = 'Password must be at least 8 characters';
  static const passwordTooLong = 'Password must be at most 72 characters';
  static const passwordTooManyBytes =
      'Password must be at most 72 bytes; some characters take more than one';
  static const confirmRequired = 'Please confirm your password';
  static const passwordsMismatch = "Passwords don't match";

  static const passwordChangeSuccess = 'Password changed successfully';
  static const passwordChangeError = 'Failed to change password';
  static const incorrectCurrentTitle = 'Incorrect current password';
  static const incorrectCurrentMessage =
      'Please check your current password and try again';
}
