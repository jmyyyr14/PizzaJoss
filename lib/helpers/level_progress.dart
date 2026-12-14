import 'package:shared_preferences/shared_preferences.dart';

class LevelProgress {
  static const String _keyMaxLevel = 'max_level_unlocked';
  static const int minLevel = 1;
  static const int maxUnlockedValue = 4; // 4 indicates all 3 levels completed.

  static Future<int> getMaxLevelUnlocked() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_keyMaxLevel) ?? minLevel;
      return saved.clamp(minLevel, maxUnlockedValue);
    } catch (_) {
      return minLevel;
    }
  }

  static Future<void> unlockLevel(int level) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = (prefs.getInt(_keyMaxLevel) ?? minLevel).clamp(
        minLevel,
        maxUnlockedValue,
      );
      final target = level.clamp(minLevel, maxUnlockedValue);
      if (target > current) {
        await prefs.setInt(_keyMaxLevel, target);
      }
    } catch (_) {}
  }

  static int completedLevelsFromMax(int maxLevelUnlocked) {
    return (maxLevelUnlocked - 1).clamp(0, 3);
  }

  static Future<void> resetProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyMaxLevel);
    } catch (_) {}
  }
}
