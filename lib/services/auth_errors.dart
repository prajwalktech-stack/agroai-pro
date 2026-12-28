String mapAuthErrorCode(String? code) {
  switch (code) {
    case 'invalid-email':
      return 'Invalid email address.';
    case 'user-disabled':
      return 'This account has been disabled.';
    case 'user-not-found':
      return 'No account found for that email.';
    case 'wrong-password':
      return 'Incorrect password.';
    case 'email-already-in-use':
      return 'An account already exists with that email.';
    case 'weak-password':
      return 'Password is too weak.';
    case 'invalid-verification-code':
      return 'Invalid verification code.';
    case 'invalid-verification-id':
      return 'Invalid verification id.';
    case 'quota-exceeded':
      return 'SMS quota exceeded. Try again later.';
    default:
      return 'Authentication failed. Please try again.';
  }
}
