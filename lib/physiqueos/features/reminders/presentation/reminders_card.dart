// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/presentation/undo.dart';
import 'package:opennutritracker/physiqueos/features/reminders/data/reminder_repository.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder.dart';
import 'package:opennutritracker/physiqueos/features/reminders/domain/reminder_notifications.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/training_week_loader.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// On Today: what to remember every day, each with a tick for today.
class RemindersCard extends StatefulWidget {
  const RemindersCard({super.key});

  @override
  State<RemindersCard> createState() => _RemindersCardState();
}

class _RemindersCardState extends State<RemindersCard>
    with AutomaticKeepAliveClientMixin, OffersUndo {
  static final _log = Logger('RemindersCard');

  List<Reminder>? _reminders;
  DateTime? _today;
  int _reads = 0;

  ReminderRepository get _repository => locator<ReminderRepository>();

  // Built anew on scrolling back, it would grow and make the page jump.
  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  // Home rebuilds after each of its reloads.
  @override
  void didUpdateWidget(RemindersCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  Future<void> _read() async {
    final read = ++_reads;
    try {
      final today = await loadToday();
      final reminders = await _repository.getAll();
      if (!mounted || read != _reads) return;
      setState(() {
        _today = today;
        _reminders = reminders;
      });
    } on Object catch (e, stack) {
      _log.warning('Could not read the reminders', e, stack);
    }
  }

  Future<bool> _change(Future<void> Function() save) async {
    final saved = await saveOrTell(context, save);
    if (mounted) await _read();
    return saved;
  }

  /// A notification is extra: the reminder stays on Today without one.
  Future<void> _notify(PhysiqueStrings l10n, {bool ask = false}) async {
    if (!locator.isRegistered<ReminderNotifications>()) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final notifications = locator<ReminderNotifications>();
      if (ask && !await notifications.allow()) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.reminderNotAllowed)),
        );
        return;
      }
      await notifications.refresh(l10n);
    } on Object catch (e, stack) {
      _log.warning('Could not set the notification', e, stack);
    }
  }

  Future<void> _add() async {
    final l10n = physiqueStringsOf(context);
    final added = await showDialog<(String, int)>(
      context: context,
      builder: (_) => const _ReminderDialog(),
    );
    if (added == null || !mounted) return;
    final (text, minute) = added;
    await _change(() async {
      if (await _repository.add(text, minute) == null) {
        throw StateError('Too many reminders');
      }
    });
    if (mounted) await _notify(l10n, ask: true);
  }

  Future<void> _edit(Reminder reminder) async {
    final l10n = physiqueStringsOf(context);
    final changed = await showDialog<(String, int)>(
      context: context,
      builder: (_) => _ReminderDialog(reminder: reminder),
    );
    if (changed == null || !mounted) return;
    final (text, minute) = changed;
    await _change(() => _repository.save(reminder.changed(text, minute)));
    if (mounted) await _notify(l10n);
  }

  Future<void> _delete(Reminder reminder) async {
    final l10n = physiqueStringsOf(context);
    final deleted = await _change(() => _repository.delete(reminder));
    if (!mounted) return;
    if (deleted) {
      offerUndo(l10n.removed(reminder.text), () async {
        // With a number of its own, should its old one be taken by now.
        await _change(() async {
          final taken = (await _repository.getAll()).any(
            (other) => other.slot == reminder.slot,
          );
          taken
              ? await _repository.add(reminder.text, reminder.minute)
              : await _repository.save(reminder);
        });
        if (mounted) await _notify(l10n);
      });
    }
    await _notify(l10n);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final reminders = _reminders;
    final today = _today;
    if (reminders == null || today == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: Dimens.spacing8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Dimens.spacing16,
                vertical: Dimens.spacing8,
              ),
              child: Text(l10n.reminders, style: texts.titleMedium),
            ),
            for (final (index, reminder) in reminders.indexed)
              Semantics(
                identifier: 'home-reminder-${index + 1}',
                child: CheckboxListTile(
                  controlAffinity: ListTileControlAffinity.leading,
                  checkboxShape: const CircleBorder(),
                  value: reminder.isDoneOn(today),
                  onChanged: (done) => _change(
                    () => _repository.save(
                      reminder.done(done == true ? today : null),
                    ),
                  ),
                  title: Text(
                    reminder.text,
                    style: reminder.isDoneOn(today)
                        ? TextStyle(
                            color: scheme.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                          )
                        : null,
                  ),
                  subtitle: Text(
                    TimeOfDay(
                      hour: reminder.minute ~/ 60,
                      minute: reminder.minute % 60,
                    ).format(context),
                  ),
                  secondary: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        identifier: 'home-reminder-edit-${index + 1}',
                        child: IconButton(
                          tooltip: l10n.reminderEdit,
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          onPressed: () => unawaited(_edit(reminder)),
                        ),
                      ),
                      Semantics(
                        identifier: 'home-reminder-delete-${index + 1}',
                        child: IconButton(
                          tooltip: l10n.reminderDelete,
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => unawaited(_delete(reminder)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (reminders.length < ReminderRepository.most)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  identifier: 'home-reminder-add',
                  child: TextButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.reminderAdd),
                    onPressed: _add,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Asks what and when, starting from [reminder]. Returns the two.
class _ReminderDialog extends StatefulWidget {
  final Reminder? reminder;

  const _ReminderDialog({this.reminder});

  @override
  State<_ReminderDialog> createState() => _ReminderDialogState();
}

class _ReminderDialogState extends State<_ReminderDialog> {
  late final _text = TextEditingController(text: widget.reminder?.text);

  late TimeOfDay _time = switch (widget.reminder?.minute) {
    final minute? => TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    // Evening, when the next day gets prepared.
    null => const TimeOfDay(hour: 21, minute: 0),
  };

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: _time);
    if (time != null && mounted) setState(() => _time = time);
  }

  void _save() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop((text, _time.hour * 60 + _time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final material = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.reminder == null ? l10n.reminderAdd : l10n.reminderEdit,
      ),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Dimens.spacing12,
        children: [
          Semantics(
            identifier: 'reminder-text',
            child: TextField(
              controller: _text,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(60)],
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(hintText: l10n.reminderHint),
            ),
          ),
          Semantics(
            identifier: 'reminder-time',
            child: OutlinedButton.icon(
              icon: const Icon(Icons.schedule_rounded),
              label: Text(_time.format(context)),
              onPressed: _pickTime,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(material.cancelButtonLabel),
        ),
        Semantics(
          identifier: 'reminder-save',
          child: ValueListenableBuilder(
            valueListenable: _text,
            builder: (context, typed, _) => FilledButton(
              onPressed: typed.text.trim().isEmpty ? null : _save,
              child: Text(material.saveButtonLabel),
            ),
          ),
        ),
      ],
    );
  }
}
