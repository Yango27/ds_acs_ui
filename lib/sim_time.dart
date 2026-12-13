import 'package:acs_ui/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:logging/logging.dart';

final Logger _logger = Logger('SimulatedTime');

// Date and time sent to the server with each action: the real one, or a simulated one chosen
// by the user. With a simulated time the demo can show the schedules of the users (e.g. on
// a Sunday at 22:00 only the admin can do anything), whatever the real day of the demo.
// The simulated time is fixed (it doesn't advance), so the case shown doesn't change in the
// middle of the demo. The backend needs no change: it already receives the date and time

// Date / time shortcuts for the demo, each one shows a different case.
// Fixed dates inside the period of the groups (Sep 2026 - Mar 2027), except the last one
class TimePreset {
  final DateTime dateTime;
  final String? labelKey; // null: the label is the day and the hour, e.g. "Tue 10:00"

  const TimePreset(this.dateTime, [this.labelKey]);
}

final List<TimePreset> timePresets = <TimePreset>[
  TimePreset(DateTime(2026, 12, 15, 10, 0)), // Tuesday: everybody inside their schedule
  TimePreset(DateTime(2026, 12, 12, 12, 0)), // Saturday: managers yes, employees no
  TimePreset(DateTime(2026, 12, 13, 22, 0)), // Sunday night: only the admin
  TimePreset(DateTime(2027, 4, 6, 10, 0), 'preset.out_period'), // after the period: only admin
];

// Singleton: SimulatedTime.instance. Real time every time the app starts
class SimulatedTime extends ChangeNotifier {
  static final SimulatedTime instance = SimulatedTime._();

  SimulatedTime._();

  bool _enabled = false;
  DateTime _dateTime = timePresets.first.dateTime;

  bool get enabled => _enabled;

  DateTime get dateTime => _dateTime;

  // the date and time to use in the requests: the simulated one, or the real one
  DateTime now() => _enabled ? _dateTime : DateTime.now();

  void setEnabled(bool enabled) {
    _enabled = enabled;
    _logger.info(enabled ? "Simulated time: $_dateTime" : "Real time");
    notifyListeners();
  }

  // choosing a date / time also activates the simulation
  void setDateTime(DateTime dateTime) {
    _dateTime = dateTime;
    _enabled = true;
    _logger.info("Simulated time: $dateTime");
    notifyListeners();
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

// "Tue 15/12/2026 · 10:00", with the day in the language of the app
String formatWhen(BuildContext context, DateTime t) =>
    "${tr(context, 'day.${t.weekday}')} ${t.day}/${t.month}/${t.year} · "
    "${_two(t.hour)}:${_two(t.minute)}";

String _presetLabel(BuildContext context, TimePreset preset) => preset.labelKey != null
    ? tr(context, preset.labelKey!)
    : "${tr(context, 'day.${preset.dateTime.weekday}')} "
        "${_two(preset.dateTime.hour)}:${_two(preset.dateTime.minute)}";

// date picker and then time picker of Flutter. If one of them is cancelled, nothing changes
Future<void> pickSimulatedTime(BuildContext context) async {
  final SimulatedTime sim = SimulatedTime.instance;
  final DateTime? day = await showDatePicker(
    context: context,
    initialDate: sim.dateTime,
    firstDate: DateTime(2020),
    lastDate: DateTime(2101),
  );
  if (day == null || !context.mounted) {
    return;
  }
  final TimeOfDay? time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(sim.dateTime),
  );
  if (time == null) {
    return;
  }
  sim.setDateTime(DateTime(day.year, day.month, day.day, time.hour, time.minute));
}

// Control of the time: real / simulated, the simulated date with a button to change it,
// and the shortcuts. Used in the drawer and in ScreenUsers
class TimeControl extends StatelessWidget {
  const TimeControl({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SimulatedTime.instance,
      builder: (BuildContext context, Widget? child) {
        final SimulatedTime sim = SimulatedTime.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: <ButtonSegment<bool>>[
                ButtonSegment<bool>(
                    value: false,
                    icon: const Icon(Icons.schedule),
                    label: Text(tr(context, 'time.real'))),
                ButtonSegment<bool>(
                    value: true,
                    icon: const Icon(Icons.history_toggle_off),
                    label: Text(tr(context, 'time.simulated'))),
              ],
              selected: <bool>{sim.enabled},
              onSelectionChanged: (Set<bool> selection) => sim.setEnabled(selection.first),
            ),
            const SizedBox(height: 8),
            // the simulated date, also when it's not active, so you see what you would use
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    formatWhen(context, sim.dateTime),
                    style: TextStyle(
                        fontSize: 15,
                        color: sim.enabled
                            ? null
                            : Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_calendar),
                  tooltip: tr(context, 'time.edit'),
                  onPressed: () => pickSimulatedTime(context),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: <Widget>[
                for (final TimePreset preset in timePresets)
                  ActionChip(
                    label: Text(_presetLabel(context, preset)),
                    onPressed: () => sim.setDateTime(preset.dateTime),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// Amber strip under the header, only while the time is simulated, so that during the demo it's
// always clear that the time is not the real one. Tapping it changes the date / time
class TimeBanner extends StatelessWidget {
  const TimeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: SimulatedTime.instance,
      builder: (BuildContext context, Widget? child) {
        final SimulatedTime sim = SimulatedTime.instance;
        if (!sim.enabled) {
          return const SizedBox.shrink(); // real time: nothing
        }
        final bool dark = Theme.of(context).brightness == Brightness.dark;
        // a rounded strip under the header, with margins like the cards of the screen
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Material(
            color: dark ? Colors.amber.shade900 : Colors.amber.shade100,
            borderRadius: BorderRadius.circular(12),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => pickSimulatedTime(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: <Widget>[
                    const Icon(Icons.history_toggle_off, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        trf(context, 'time.banner', {'when': formatWhen(context, sim.dateTime)}),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    TextButton(
                      onPressed: () => pickSimulatedTime(context),
                      child: Text(tr(context, 'time.change')),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: tr(context, 'time.back_real'),
                      onPressed: () => sim.setEnabled(false), // back to the real time
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
