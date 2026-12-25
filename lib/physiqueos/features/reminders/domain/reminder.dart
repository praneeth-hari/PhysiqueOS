// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Something the user wants to be reminded of every day, such as soaking chia
/// seeds in the evening.
class Reminder {
  final String id;
  final String text;

  /// Minutes after midnight.
  final int minute;

  /// Which of the app's notification numbers is this one's.
  final int slot;

  /// The day it was last ticked off. Null for one never done.
  final DateTime? doneDay;

  const Reminder({
    required this.id,
    required this.text,
    required this.minute,
    required this.slot,
    this.doneDay,
  });

  bool isDoneOn(DateTime day) => doneDay == day;

  /// Ticked off on [day], or not at all with null.
  Reminder done(DateTime? day) =>
      Reminder(id: id, text: text, minute: minute, slot: slot, doneDay: day);

  Reminder changed(String text, int minute) => Reminder(
    id: id,
    text: text,
    minute: minute,
    slot: slot,
    doneDay: doneDay,
  );

  factory Reminder.fromJson(String id, Map<String, dynamic> json) {
    final minute = json['minute'] as int;
    final slot = json['slot'] as int;
    if (minute < 0 || minute >= 24 * 60 || slot < 0) {
      throw const FormatException('Not a reminder');
    }
    return Reminder(
      id: id,
      text: json['text'] as String,
      minute: minute,
      slot: slot,
      doneDay: DateTime.tryParse(json['done'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
    'text': text,
    'minute': minute,
    'slot': slot,
    'done': ?doneDay?.toIso8601String(),
  };
}
