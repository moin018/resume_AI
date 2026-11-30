class UserProfile {
  const UserProfile({
    this.displayName = '',
    this.targetRole = '',
    this.aiConsent = false,
  });

  final String displayName;
  final String targetRole;

  /// True once the user explicitly allowed their text to be sent to the AI provider.
  final bool aiConsent;

  UserProfile copyWith({String? displayName, String? targetRole, bool? aiConsent}) => UserProfile(
        displayName: displayName ?? this.displayName,
        targetRole: targetRole ?? this.targetRole,
        aiConsent: aiConsent ?? this.aiConsent,
      );
}
