class TimerItem {
  final String id;
  final String name;
  final int totalSeconds;
  int remainingSeconds;
  bool isPaused;
  bool isCompleted;

  TimerItem({
    required this.id,
    required this.name,
    required this.totalSeconds,
  })  : remainingSeconds = totalSeconds,
        isPaused = false,
        isCompleted = false;

  bool get isRunning => !isPaused && !isCompleted && remainingSeconds > 0;

  double get progress {
    if (totalSeconds == 0) return 1.0;
    return (totalSeconds - remainingSeconds) / totalSeconds;
  }

  bool get isUrgent => isRunning && remainingSeconds <= 10;

  String get formattedTime {
    if (remainingSeconds <= 0) return '00:00';
    final m = remainingSeconds ~/ 60;
    final s = remainingSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'totalSeconds': totalSeconds,
        'remainingSeconds': remainingSeconds,
        'isPaused': isPaused,
        'isCompleted': isCompleted,
      };

  factory TimerItem.fromJson(Map<String, dynamic> json) {
    final item = TimerItem(
      id: json['id'] as String,
      name: json['name'] as String,
      totalSeconds: json['totalSeconds'] as int,
    );
    item.remainingSeconds = json['remainingSeconds'] as int;
    item.isPaused = json['isPaused'] as bool;
    item.isCompleted = json['isCompleted'] as bool;
    return item;
  }
}
