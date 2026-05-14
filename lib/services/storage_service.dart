import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/timer_item.dart';

typedef LoadResult = ({List<TimerItem> items, List<String> justCompleted});

class StorageService {
  static const _key = 'timers_v1';

  /// Saves all timers. Running timers get a [savedAt] timestamp so elapsed
  /// time can be calculated correctly when the app restarts.
  static Future<void> saveTimers(List<TimerItem> timers) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().toIso8601String();

    final list = timers.map((t) {
      final j = t.toJson();
      if (!t.isPaused && !t.isCompleted && t.remainingSeconds > 0) {
        j['savedAt'] = now;
      }
      return j;
    }).toList();

    await prefs.setString(_key, jsonEncode(list));
  }

  /// Loads timers and adjusts remaining time for timers that were running
  /// when the app was last closed. Returns the adjusted list plus names of
  /// any timers that completed while the app was away.
  static Future<LoadResult> loadTimers() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_key);
    if (str == null) return (items: <TimerItem>[], justCompleted: <String>[]);

    try {
      final raw = jsonDecode(str) as List;
      final items = <TimerItem>[];
      final justCompleted = <String>[];
      final now = DateTime.now();

      for (final entry in raw) {
        final json = entry as Map<String, dynamic>;
        final item = TimerItem.fromJson(json);

        // Only adjust timers that were actively running when saved
        final wasRunning =
            !(json['isPaused'] as bool) && !(json['isCompleted'] as bool);

        if (wasRunning && item.remainingSeconds > 0) {
          final savedAtStr = json['savedAt'] as String?;
          if (savedAtStr != null) {
            final elapsed =
                now.difference(DateTime.parse(savedAtStr)).inSeconds;
            if (elapsed >= item.remainingSeconds) {
              item.remainingSeconds = 0;
              item.isCompleted = true;
              justCompleted.add(item.name);
            } else if (elapsed > 0) {
              item.remainingSeconds -= elapsed;
            }
          }
        }

        items.add(item);
      }

      return (items: items, justCompleted: justCompleted);
    } catch (_) {
      return (items: <TimerItem>[], justCompleted: <String>[]);
    }
  }
}
