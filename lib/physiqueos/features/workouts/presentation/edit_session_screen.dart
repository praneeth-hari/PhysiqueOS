// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/refresh_logged_days.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_look.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout_activity_linker.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercises_editor.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/finish_workout_sheet.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Corrects a finished workout. Nothing is stored before Save.
class EditSessionScreen extends StatefulWidget {
  final WorkoutSession session;

  const EditSessionScreen({super.key, required this.session});

  static Future<void> open(BuildContext context, WorkoutSession session) =>
      Navigator.of(context).push(
        TrainingRoute<void>(
          builder: (_) => EditSessionScreen(session: session),
        ),
      );

  @override
  State<EditSessionScreen> createState() => _EditSessionScreenState();
}

class _EditSessionScreenState extends State<EditSessionScreen> {
  final _stamp = ProfileStamp.now();
  late final _name = TextEditingController(text: widget.session.name);
  late final _minutesBefore = '${widget.session.minutes.round()}';
  late final _minutes = TextEditingController(text: _minutesBefore);
  late DateTime _start = widget.session.start;
  late int? _effort = widget.session.effort;
  late List<SessionExercise> _exercises = widget.session.exercises;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _minutes.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _name.text.trim() != widget.session.name ||
      _minutes.text != _minutesBefore ||
      _start != widget.session.start ||
      _effort != widget.session.effort ||
      jsonEncode(_exercises) != jsonEncode(widget.session.exercises);

  bool get _isStartFuture => _start.isAfter(DateTime.now());

  /// The corrected workout, or null while something is missing.
  WorkoutSession? get _corrected {
    final name = _name.text.trim();
    // To the second, unless the user entered another length.
    final length = _minutes.text == _minutesBefore
        ? widget.session.end!.difference(widget.session.start)
        : switch (parseWorkoutMinutes(_minutes.text)) {
            final minutes? => Duration(minutes: minutes),
            null => null,
          };
    if (name.isEmpty || length == null || _isStartFuture) return null;
    final session = widget.session
        .copyWith(
          name: name,
          start: _start,
          end: _start.add(length),
          effort: _effort,
          exercises: _exercises,
        )
        .allDone;
    return session.exercises.isEmpty ? null : session;
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _start.isAfter(now) ? now : _start,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (day == null || !mounted) return;
    setState(
      () => _start = _start.copyWith(
        year: day.year,
        month: day.month,
        day: day.day,
      ),
    );
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_start),
    );
    if (time == null || !mounted) return;
    setState(
      () => _start = _start.copyWith(hour: time.hour, minute: time.minute),
    );
  }

  Future<void> _save(WorkoutSession session) async {
    setState(() => _busy = true);
    final saved = await saveOrTell(
      context,
      () =>
          locator<WorkoutActivityLinker>().correct(session, startedOn: _stamp),
    );
    if (saved) refreshLoggedDays();
    if (!mounted) return;
    setState(() => _busy = false);
    if (saved) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final corrected = _corrected;
    return AskBeforeLeaving(
      hasChanges: _hasChanges && !_busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.gymEdit),
          actions: [
            Semantics(
              identifier: 'session-edit-save',
              child: TextButton(
                onPressed: _busy || corrected == null
                    ? null
                    : () => _save(corrected),
                child: Text(S.of(context).buttonSaveLabel),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: LoadOrRetry(
            load: () async =>
                LiftUnit.of(await locator<GetConfigUsecase>().getConfig()),
            builder: (context, unit, _) => SingleChildScrollView(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    identifier: 'session-edit-name',
                    child: TextField(
                      controller: _name,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(labelText: l10n.gymName),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  _startRow(l10n),
                  const SizedBox(height: Dimens.spacing12),
                  Semantics(
                    identifier: 'session-edit-minutes',
                    child: TextField(
                      controller: _minutes,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: InputDecoration(labelText: l10n.gymDuration),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(height: Dimens.spacing16),
                  EffortSlider(
                    id: 'session-edit-effort',
                    effort: _effort ?? defaultEffort,
                    onChanged: (effort) => setState(() => _effort = effort),
                  ),
                  const SizedBox(height: Dimens.spacing16),
                  ExercisesEditor(
                    initial: _exercises,
                    unit: unit,
                    onChanged: (exercises) =>
                        setState(() => _exercises = exercises),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _startRow(PhysiqueStrings l10n) {
    final language = Localizations.localeOf(context).toLanguageTag();
    final theme = Theme.of(context);
    Widget button(String id, IconData icon, String label, VoidCallback onTap) =>
        Semantics(
          identifier: id,
          child: OutlinedButton.icon(
            icon: Icon(icon),
            label: Text(label),
            onPressed: onTap,
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Dimens.spacing4,
      children: [
        Text(l10n.gymStarted, style: theme.textTheme.bodySmall),
        Wrap(
          spacing: Dimens.spacing8,
          children: [
            button(
              'session-edit-day',
              Icons.event_rounded,
              DateFormat.yMMMEd(language).format(_start),
              _pickDay,
            ),
            button(
              'session-edit-time',
              Icons.schedule_rounded,
              TimeOfDay.fromDateTime(_start).format(context),
              _pickTime,
            ),
          ],
        ),
        if (_isStartFuture)
          Text(
            l10n.gymStartFuture,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
