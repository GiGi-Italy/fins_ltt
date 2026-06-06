class LogEvent {
  final DateTime timestamp;
  final String message;

  const LogEvent({
    required this.timestamp,
    required this.message,
  });

  @override
  String toString() {
    return '[$timestamp] $message';
  }
}
