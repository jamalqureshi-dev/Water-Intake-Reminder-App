import 'package:shared_preferences/shared_preferences.dart';

/// Saves and loads the app's data on the phone.
class StorageService {
  final _prefs = SharedPreferencesAsync();

  /// Today's date, for example 2026-12-28.
  static String today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<int> loadIntake() async {
    // Water saved on an earlier day does not count today.
    if (await _prefs.getString('date') != today()) return 0;
    return await _prefs.getInt('intake') ?? 0;
  }

  Future<void> saveIntake(int ml) async {
    await _prefs.setString('date', today());
    await _prefs.setInt('intake', ml);
  }

  Future<int> loadGoal() async => await _prefs.getInt('goal') ?? 2000;
  Future<void> saveGoal(int ml) => _prefs.setInt('goal', ml);

  Future<int> loadInterval() async => await _prefs.getInt('interval') ?? 60;
  Future<void> saveInterval(int minutes) => _prefs.setInt('interval', minutes);

  Future<bool> loadRemindersOn() async =>
      await _prefs.getBool('remindersOn') ?? false;
  Future<void> saveRemindersOn(bool on) => _prefs.setBool('remindersOn', on);
}
