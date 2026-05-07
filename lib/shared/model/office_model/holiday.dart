class Holiday {
  final String dateString; // Format: YYYY-MM-DD
  final String? description;

  Holiday({required this.dateString, this.description});

  factory Holiday.fromJson(Map<String, dynamic> json) {
    return Holiday(
      dateString: json['date_string'] ?? '',
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() => {
    'date_string': dateString,
    'description': description,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Holiday &&
          runtimeType == other.runtimeType &&
          dateString == other.dateString;

  @override
  int get hashCode => dateString.hashCode;
}
