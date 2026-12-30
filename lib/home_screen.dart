import 'dart:async';

import 'package:flutter/material.dart';

import 'notification_service.dart';
import 'storage_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  // Reminder choices, in minutes.
  static const _intervals = [30, 60, 120];

  final _storage = StorageService();
  Timer? _timer;
  bool _loading = true;
  bool _remindersOn = false;
  String _date = StorageService.today();
  int _intake = 0;
  int _goal = 2000;
  int _interval = 60;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Catches midnight while the app is open.
    _timer = Timer.periodic(
        const Duration(minutes: 1), (_) => setState(_checkNewDay));
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(_checkNewDay);
  }

  void _checkNewDay() {
    final today = StorageService.today();
    if (_date != today) {
      _date = today;
      _intake = 0;
    }
  }

  Future<void> _load() async {
    final intake = await _storage.loadIntake();
    final goal = await _storage.loadGoal();
    final saved = await _storage.loadInterval();
    final interval = _intervals.contains(saved) ? saved : 60;
    var on = await _storage.loadRemindersOn();
    if (on) {
      on = await NotificationService.isAllowed();
      // Restart reminders in case Android stopped the app.
      if (on) await NotificationService.schedule(interval);
    }
    if (!mounted) return;
    setState(() {
      _intake = intake;
      _goal = goal;
      _interval = interval;
      _remindersOn = on;
      _loading = false;
    });
  }

  void _add(int ml) {
    setState(() {
      _checkNewDay();
      _intake += ml;
    });
    _storage.saveIntake(_intake);
  }

  Future<void> _addCustom() async {
    final ml = await _askForAmount('Add water');
    if (ml != null && mounted) _add(ml);
  }

  Future<void> _changeGoal() async {
    final ml = await _askForAmount('New daily goal');
    if (ml == null || !mounted) return;
    setState(() => _goal = ml);
    await _storage.saveGoal(ml);
  }

  Future<int?> _askForAmount(String title) {
    var input = '';
    return showDialog<int>(
      context: context,
      builder: (context) {
        void submit() {
          final value = int.tryParse(input);
          if (value != null && value > 0 && value <= 10000) {
            Navigator.pop(context, value);
          }
        }

        return AlertDialog(
          title: Text(title),
          content: TextField(
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              suffixText: 'ml',
              helperText: 'Enter 1 to 10000',
            ),
            onChanged: (value) => input = value,
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(onPressed: submit, child: const Text('OK')),
          ],
        );
      },
    );
  }

  Future<bool> _askPermission() async {
    final allowed = await NotificationService.requestPermission();
    if (!allowed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Allow notifications in your phone Settings first.'),
      ));
    }
    return allowed;
  }

  Future<void> _toggleReminders(bool on) async {
    if (on) {
      if (!await _askPermission()) return;
      await NotificationService.schedule(_interval);
    } else {
      await NotificationService.cancel();
    }
    await _storage.saveRemindersOn(on);
    if (mounted) setState(() => _remindersOn = on);
  }

  Future<void> _changeInterval(int minutes) async {
    setState(() => _interval = minutes);
    await _storage.saveInterval(minutes);
    if (_remindersOn) await NotificationService.schedule(minutes);
  }

  Future<void> _sendTest() async {
    if (await _askPermission()) await NotificationService.showTest();
  }

  String _label(int minutes) {
    if (minutes < 60) return '$minutes min';
    return minutes == 60 ? '1 hour' : '${minutes ~/ 60} hours';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final remaining = _goal - _intake;

    return Scaffold(
      appBar: AppBar(title: const Text('Water Reminder')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: SizedBox.square(
                dimension: 230,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: (_intake / _goal).clamp(0.0, 1.0),
                      strokeWidth: 18,
                      strokeCap: StrokeCap.round,
                      backgroundColor: colors.primaryContainer,
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$_intake ml',
                          style: text.displaySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text('of $_goal ml today'),
                        Text('${(_intake * 100 / _goal).round()}%'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              remaining > 0
                  ? '$remaining ml left to reach your goal'
                  : 'Goal reached. Great job! 🎉',
              textAlign: TextAlign.center,
              style: text.titleMedium,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _add(250),
                    icon: const Icon(Icons.local_drink),
                    label: const Text('Glass\n250 ml'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _add(500),
                    icon: const Icon(Icons.water_drop),
                    label: const Text('Bottle\n500 ml'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _addCustom,
              icon: const Icon(Icons.add),
              label: const Text('Custom amount'),
            ),
            TextButton.icon(
              onPressed: _changeGoal,
              icon: const Icon(Icons.flag),
              label: const Text('Change daily goal'),
            ),
            const Divider(height: 32),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Water reminders'),
              subtitle: Text(_remindersOn
                  ? 'On, every ${_label(_interval)}'
                  : 'Off'),
              value: _remindersOn,
              onChanged: _toggleReminders,
            ),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final m in _intervals)
                  ButtonSegment(value: m, label: Text(_label(m))),
              ],
              selected: {_interval},
              onSelectionChanged: (s) => _changeInterval(s.first),
            ),
            TextButton(
              onPressed: _sendTest,
              child: const Text('Send test notification'),
            ),
          ],
        ),
      ),
    );
  }
}
