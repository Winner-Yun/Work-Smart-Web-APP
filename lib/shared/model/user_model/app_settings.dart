class AppSettings {
  final bool notificationsEnabled;

  AppSettings({required this.notificationsEnabled});

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      notificationsEnabled: json['notifications_enabled'] ?? true,
    );
  }

  /// Creates default app settings for new users
  static AppSettings getDefaults() {
    return AppSettings(notificationsEnabled: true);
  }

  /// Converts to JSON for Firestore storage
  Map<String, dynamic> toJson() {
    return {'notifications_enabled': notificationsEnabled};
  }
}
