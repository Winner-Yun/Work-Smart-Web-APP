class TelegramAccount {
  final bool isConnected;
  final String telegramId;
  final String telegramUsername;

  TelegramAccount({
    required this.isConnected,
    required this.telegramId,
    required this.telegramUsername,
  });

  factory TelegramAccount.fromJson(Map<String, dynamic> json) {
    return TelegramAccount(
      isConnected: json['is_connected'] ?? false,
      telegramId: json['telegram_id'] ?? json['uid'] ?? '',
      telegramUsername: json['telegram_username'] ?? '',
    );
  }

  /// Creates default telegram account for new users
  static TelegramAccount getDefaults() {
    return TelegramAccount(
      isConnected: false,
      telegramId: '',
      telegramUsername: '',
    );
  }

  /// Converts to JSON for Firestore storage
  Map<String, dynamic> toJson() {
    return {
      'is_connected': isConnected,
      'uid': telegramId,
      'telegram_id': telegramId,
      'telegram_username': telegramUsername,
    };
  }
}
