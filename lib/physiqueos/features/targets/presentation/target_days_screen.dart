// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_service.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_day_type.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Targets → Change a day: gives one day, past ones included, the targets of
/// a day type.
class TargetDaysScreen extends StatefulWidget {
  const TargetDaysScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const TargetDaysScreen()));

  @override
  State<TargetDaysScreen> createState() => _TargetDaysScreenState();
}

class _TargetDaysScreenState extends State<TargetDaysScreen> {
  static final _log = Logger('TargetDaysScreen');

  late ProfileStamp _stamp;
  TargetDays? _days;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _stamp = ProfileStamp.now();
    TargetDays? days;
    try {
      days = await locator<TargetService>().recentDays();
    } on Object catch (e, stack) {
      _log.severe('Could not load the days', e, stack);
    }
    if (!mounted) return;
    setState(() {
      _days = days;
      _failed = days == null;
    });
  }

  Future<void> _change(TargetDays days, TargetDay day) async {
    final type = await showModalBottomSheet<TargetDayType>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) =>
          _DaySheet(title: _title(context, days, day), day: day, days: days),
    );
    if (type == null || !mounted) return;
    await applyDayType(context, day.day, type, startedOn: _stamp);
    if (mounted) await _load();
  }

  static String _title(BuildContext context, TargetDays days, TargetDay day) =>
      day.day == days.today
      ? physiqueStringsOf(context).targetsDaysToday
      : DateFormat.yMMMEd(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(day.day);

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final days = _days;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.targetsDaysOpen)),
      body: SafeArea(
        child: days != null
            ? _list(context, l10n, days)
            : _failed
            ? _error(l10n)
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Widget _list(BuildContext context, PhysiqueStrings l10n, TargetDays days) =>
      ListView.builder(
        itemCount: days.days.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Text(l10n.targetsDaysHelp),
            );
          }
          final day = days.days[index - 1];
          return Semantics(
            identifier:
                'target-day-${DateFormat('yyyy-MM-dd', 'en').format(day.day)}',
            child: ListTile(
              title: Text(_title(context, days, day)),
              subtitle: Text(_describe(context, l10n, day)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _change(days, day),
            ),
          );
        },
      );

  Widget _error(PhysiqueStrings l10n) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Dimens.spacing24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.targetsLoadError, textAlign: TextAlign.center),
          const SizedBox(height: Dimens.spacing12),
          Semantics(
            identifier: 'target-days-retry',
            child: FilledButton(
              onPressed: () {
                setState(() => _failed = false);
                _load();
              },
              child: Text(l10n.targetsRetry),
            ),
          ),
        ],
      ),
    ),
  );
}

/// "Training day · 2700 kcal"
String _describe(BuildContext context, PhysiqueStrings l10n, TargetDay day) => [
  day.type?.dayLabel(l10n) ?? l10n.targetsDaysKept,
  if (day.kcalGoal case final kcal?)
    EnergyDisplay.formatWithUnit(context, kcal),
].join(' · ');

/// Every type can be chosen, the day's own included: its targets may have
/// changed since. Closes with the choice.
class _DaySheet extends StatelessWidget {
  final String title;
  final TargetDay day;
  final TargetDays days;

  const _DaySheet({required this.title, required this.day, required this.days});

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final text = Theme.of(context).textTheme;
    const inset = EdgeInsets.symmetric(horizontal: Dimens.spacing24);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: inset,
            child: Text(title, style: text.titleLarge),
          ),
          Padding(padding: inset, child: Text(_describe(context, l10n, day))),
          const SizedBox(height: Dimens.spacing8),
          for (final MapEntry(key: type, value: base) in days.base.entries)
            Semantics(
              identifier: 'target-day-apply-${type.name}',
              child: ListTile(
                contentPadding: inset,
                title: Text(type.dayLabel(l10n)),
                subtitle: Text(
                  l10n.targetsDaysBase(
                    EnergyDisplay.formatWithUnit(context, base.kcal),
                  ),
                ),
                onTap: () => Navigator.of(context).pop(type),
              ),
            ),
          const SizedBox(height: Dimens.spacing8),
          Padding(
            padding: inset,
            child: Text(l10n.targetsDaysApplyHelp, style: text.bodySmall),
          ),
        ],
      ),
    );
  }
}
