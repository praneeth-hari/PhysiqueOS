// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/steps/data/step_repository.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/daily_steps.dart';
import 'package:opennutritracker/physiqueos/features/steps/domain/step_service.dart';
import 'package:opennutritracker/physiqueos/features/steps/presentation/step_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({
  String today,
  Map<String, DailySteps> days,
  bool countsWithPhone,
  bool phoneMayCount,
  bool hasHealthConnect,
});

/// The last weeks' steps, where they come from, and entering them by hand.
class StepsScreen extends StatefulWidget {
  const StepsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const StepsScreen()));

  @override
  State<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends State<StepsScreen> {
  static const _daysShown = 30;

  final _stamp = ProfileStamp.now();
  final _service = locator<StepService>();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_service.refresh());
  }

  Future<_Loaded> _load() async {
    final steps = locator<StepRepository>();
    return (
      today: await _service.today(),
      days: await steps.getAll(),
      countsWithPhone: await steps.countsWithPhone(),
      phoneMayCount: await _service.phone.isAllowed(),
      hasHealthConnect: await _service.healthConnect.isAvailable(),
    );
  }

  static int? _parse(String text) => switch (int.tryParse(text)) {
    final steps? when steps >= 0 && steps <= DailySteps.max => steps,
    _ => null,
  };

  Future<void> _enter(DateTime day, String key, DailySteps steps) async {
    final text = await askForText(
      context,
      title: physiqueStringsOf(context).stepsEnter(_format(day)),
      initial: '${steps.steps ?? ''}',
      keyboardType: TextInputType.number,
      isValid: (text) => _parse(text) != null,
    );
    if (text == null || !mounted) return;
    await _save(key, _parse(text));
  }

  Future<void> _save(String key, int? steps) =>
      saveOrTell(context, () => _service.enter(key, steps, startedOn: _stamp));

  Future<void> _usePhone(bool on) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = physiqueStringsOf(context);
    final messenger = ScaffoldMessenger.of(context);
    PhoneCounting? result;
    await saveOrTell(context, () async {
      if (on) {
        result = await _service.startCountingWithPhone(startedOn: _stamp);
      } else {
        await _service.stopCountingWithPhone(startedOn: _stamp);
      }
    });
    if (mounted) setState(() => _busy = false);
    messenger.hideCurrentSnackBar();
    switch (result) {
      case PhoneCounting.notAllowed:
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.stepsPhoneDenied),
            action: SnackBarAction(
              label: l10n.stepsPhoneSettings,
              onPressed: _service.phone.openSettings,
            ),
          ),
        );
      case PhoneCounting.noAnswer:
        messenger.showSnackBar(SnackBar(content: Text(l10n.stepsPhoneMissing)));
      case PhoneCounting.started || null:
    }
  }

  Future<void> _useHealthConnect() async {
    final l10n = physiqueStringsOf(context);
    final messenger = ScaffoldMessenger.of(context);
    var allowed = false;
    await saveOrTell(
      context,
      () async => allowed = await _service.healthConnect.askToAllow(),
    );
    if (allowed) {
      await _service.refresh();
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.stepsHealthConnectDenied)),
      );
    }
  }

  String _format(DateTime day) => DateFormat.MMMEd(
    Localizations.localeOf(context).toLanguageTag(),
  ).format(day);

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.steps)),
      body: SafeArea(
        child: LoadOrRetry<_Loaded>(
          refreshOn: _service.changed,
          load: _load,
          builder: (context, data, _) {
            final today = DateTime.parse(data.today);
            return ListView(
              children: [
                if (data.hasHealthConnect)
                  Semantics(
                    identifier: 'steps-health-connect',
                    child: ListTile(
                      title: Text(l10n.stepsHealthConnectAsk),
                      subtitle: Text(l10n.stepsHealthConnectHelp),
                      onTap: _useHealthConnect,
                    ),
                  ),
                if (_service.phone.isSupported)
                  Semantics(
                    identifier: 'steps-phone',
                    child: SwitchListTile(
                      title: Text(l10n.stepsPhone),
                      // Allowed once, and taken back in Android's settings.
                      subtitle: Text(
                        data.countsWithPhone && !data.phoneMayCount
                            ? l10n.stepsPhoneDenied
                            : l10n.stepsPhoneHelp,
                      ),
                      value: data.countsWithPhone,
                      onChanged: _busy ? null : _usePhone,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(Dimens.spacing16),
                  child: Text(
                    l10n.stepsInfo,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                for (var ago = 0; ago < _daysShown; ago++)
                  _day(
                    l10n,
                    DateTime(today.year, today.month, today.day - ago),
                    data.days,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _day(
    PhysiqueStrings l10n,
    DateTime day,
    Map<String, DailySteps> days,
  ) {
    final key = DayBoundaryCalc.dayKeyOf(day, null);
    final steps = days[key] ?? const DailySteps();
    final total = steps.steps;
    return Semantics(
      identifier: 'steps-day-$key',
      child: ListTile(
        title: Text(_format(day)),
        subtitle: Text(
          total == null
              ? l10n.stepsNoneDay
              : '${formatSteps(context, total)} · ${steps.source!.label(l10n)}',
        ),
        onTap: () => _enter(day, key, steps),
        trailing: steps.manual == null
            ? const Icon(Icons.edit_rounded)
            : Semantics(
                identifier: 'steps-clear-$key',
                child: IconButton(
                  tooltip: l10n.stepsClear,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => _save(key, null),
                ),
              ),
      ),
    );
  }
}
