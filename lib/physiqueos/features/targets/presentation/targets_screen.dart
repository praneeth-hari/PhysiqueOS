// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/reload_diary_and_trends.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/settings/presentation/bloc/settings_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/features/targets/data/target_repository.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_profile.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_targets_draft.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/day_targets_editor.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_days_screen.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/target_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Settings → Targets: the user's own calories and macros, for a standard day
/// and optionally for training and rest days.
class TargetsScreen extends StatefulWidget {
  const TargetsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const TargetsScreen()));

  @override
  State<TargetsScreen> createState() => _TargetsScreenState();
}

class _TargetsScreenState extends State<TargetsScreen> {
  static final _log = Logger('TargetsScreen');

  final _formKey = GlobalKey<FormState>();

  UserEntity? _user;
  ConfigEntity? _config;

  /// Taken before anything is read: a save must not land in another profile.
  late ProfileStamp _stamp;
  String _savedJson = '';

  /// Whether the saved targets set any goal: only then can a day use them.
  bool _active = false;
  bool _loadFailed = false;
  bool _saving = false;

  late Map<TargetDayType, DayTargetsDraft> _drafts;

  /// The types besides standard that have targets of their own.
  final _enabled = <TargetDayType>{};

  /// The types whose draft is the user's own, also while switched off.
  final _drafted = <TargetDayType>{};
  final _schedule = <int, TargetDayType>{};

  /// Changes on a reset, so every field starts over with its new value.
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _stamp = ProfileStamp.now();
    try {
      final user = await locator<GetUserUsecase>().getUserData();
      final config = await locator<GetConfigUsecase>().getConfig();
      final profile = await locator<TargetRepository>().getProfile(
        startedOn: _stamp,
      );
      if (!mounted) return;
      setState(() {
        _user = user;
        _config = config;
        _show(profile ?? const TargetProfile());
        _savedJson = _encode(_edited());
        _active = profile != null && !profile.followsUpstream;
      });
    } on Object catch (e, stack) {
      _log.severe('Could not load the targets', e, stack);
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  void _show(TargetProfile profile) {
    _generation++;
    _drafts = {
      for (final type in TargetDayType.values)
        type: _draftOf(profile.targetsFor(type)),
    };
    _enabled
      ..clear()
      ..addAll([
        if (profile.training != null) TargetDayType.training,
        if (profile.rest != null) TargetDayType.rest,
      ]);
    _drafted
      ..clear()
      ..addAll(_enabled);
    _schedule
      ..clear()
      ..addAll(profile.schedule);
  }

  DayTargetsDraft _draftOf(DayTargets targets) => DayTargetsDraft.of(
    targets,
    base: _baseOf(targets),
    weightKg: _user!.weightKG,
  );

  BaseTargets _baseOf(DayTargets targets) =>
      TargetCalculator.baseTargets(targets, user: _user!, config: _config!);

  /// The profile as edited, or null while a value is missing or out of range.
  TargetProfile? _edited() {
    final standard = _drafts[TargetDayType.standard]!.toTargets();
    final own = {for (final type in _enabled) type: _drafts[type]!.toTargets()};
    if (standard == null || own.containsValue(null)) return null;
    return TargetProfile(
      standard: standard,
      training: own[TargetDayType.training],
      rest: own[TargetDayType.rest],
      schedule: {
        for (final weekday in _weekdays)
          if (_typeOf(weekday) case final type
              when type != TargetDayType.standard)
            weekday: type,
      },
    );
  }

  static const _weekdays = [1, 2, 3, 4, 5, 6, 7];

  /// A weekday keeps the type it was given while that type is switched off,
  /// in case it is switched on again, but counts as standard.
  TargetDayType _typeOf(int weekday) {
    final type = _schedule[weekday];
    return _enabled.contains(type) ? type! : TargetDayType.standard;
  }

  static String _encode(TargetProfile? profile) => jsonEncode(profile);

  bool get _changed => _user != null && _encode(_edited()) != _savedJson;

  void _setEnabled(TargetDayType type, bool enabled) => setState(() {
    if (!enabled) {
      _enabled.remove(type);
      return;
    }
    _enabled.add(type);
    if (!_drafted.add(type)) return;
    // A day without targets of its own had the standard ones: start there.
    final standard = _drafts[TargetDayType.standard]!.toTargets();
    if (standard != null) {
      _drafts[type] = _draftOf(standard);
    }
  });

  Future<void> _save() async {
    final invalid = _formKey.currentState!.validateGranularly();
    final profile = _edited();
    if (invalid.isNotEmpty || profile == null) {
      if (invalid.isNotEmpty) {
        await Scrollable.ensureVisible(
          invalid.first.context,
          alignment: 0.3,
          duration: const Duration(milliseconds: 200),
        );
      }
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await locator<TargetRepository>().saveProfile(
        profile,
        startedOn: _stamp,
      );
      if (saved) {
        final settings = locator<SettingsBloc>();
        // Like upstream's goal dialogs: Home computes today's goal, but the
        // Diary reads it from the stored day.
        await settings.updateTrackedDay(await settings.getCurrentLogicalDay());
        settings.add(LoadSettingsEvent());
        locator<HomeBloc>().add(const LoadItemsEvent());
        reloadDiaryAndTrends();
      }
      if (!mounted) return;
      _savedJson = _encode(profile);
      setState(() => _saving = false);
      Navigator.of(context).pop();
    } on Object catch (e, stack) {
      _log.severe('Could not save the targets', e, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(physiqueStringsOf(context).targetsSaveError)),
      );
    }
  }

  Future<void> _confirmDiscard() async {
    final s = S.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.discardChangesTitle),
        content: Text(s.discardChangesContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.dialogCancelLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.discardChangesConfirmLabel),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final s = S.of(context);
    final loaded = _user != null;
    return PopScope(
      canPop: !_saving && !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) _confirmDiscard();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.targetsTitle),
          actions: [
            Semantics(
              identifier: 'targets-save',
              child: TextButton(
                onPressed: loaded && !_saving ? _save : null,
                child: Text(s.buttonSaveLabel),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: loaded
              ? _form(context, l10n)
              : _loadFailed
              ? _error(l10n)
              : const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Widget _error(PhysiqueStrings l10n) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Dimens.spacing24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.targetsLoadError, textAlign: TextAlign.center),
          const SizedBox(height: Dimens.spacing12),
          Semantics(
            identifier: 'targets-retry',
            child: FilledButton(
              onPressed: () {
                setState(() => _loadFailed = false);
                _load();
              },
              child: Text(l10n.targetsRetry),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _form(BuildContext context, PhysiqueStrings l10n) {
    const gap = SizedBox(height: Dimens.spacing12);
    // Not a lazy list: every field must exist for the form to check it.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.targetsIntro,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: Dimens.spacing16),
            _dayCard(TargetDayType.standard),
            gap,
            _dayCard(TargetDayType.training),
            gap,
            _dayCard(TargetDayType.rest),
            if (_enabled.isNotEmpty) ...[gap, _weekCard(l10n)],
            if (_active) ...[gap, _daysCard(l10n)],
            gap,
            _TargetsCard(
              title: l10n.targetsHowItWorks,
              children: [
                Text(l10n.targetsHelpActivity),
                const SizedBox(height: Dimens.spacing8),
                Text(l10n.targetsHelpHistory),
              ],
            ),
            gap,
            Center(
              child: Semantics(
                identifier: 'targets-reset',
                child: TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() => _show(const TargetProfile())),
                  child: Text(l10n.targetsReset),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayCard(TargetDayType type) {
    final l10n = physiqueStringsOf(context);
    final standard = type == TargetDayType.standard;
    final enabled = standard || _enabled.contains(type);
    final targets = enabled ? _drafts[type]!.toTargets() : null;
    return _TargetsCard(
      title: type.dayLabel(l10n),
      children: [
        if (!standard)
          Semantics(
            identifier: 'targets-${type.name}-enabled',
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                type == TargetDayType.training
                    ? l10n.targetsTrainingDayDescription
                    : l10n.targetsRestDayDescription,
              ),
              value: enabled,
              onChanged: (value) => _setEnabled(type, value),
            ),
          ),
        if (enabled)
          DayTargetsEditor(
            key: ValueKey((type, _generation)),
            idPrefix: 'targets-${type.name}',
            draft: _drafts[type]!,
            base: targets == null ? null : _baseOf(targets),
            user: _user!,
            config: _config!,
            onChanged: () => setState(() {}),
          ),
      ],
    );
  }

  /// Works on the saved targets, not on what is being edited here.
  Widget _daysCard(PhysiqueStrings l10n) => _TargetsCard(
    title: l10n.targetsDays,
    children: [
      Text(_changed ? l10n.targetsDaysSaveFirst : l10n.targetsDaysHelp),
      const SizedBox(height: Dimens.spacing8),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          identifier: 'targets-change-day',
          child: OutlinedButton(
            onPressed: _changed || _saving
                ? null
                : () => TargetDaysScreen.open(context),
            child: Text(l10n.targetsDaysOpen),
          ),
        ),
      ),
    ],
  );

  Widget _weekCard(PhysiqueStrings l10n) {
    final names = DateFormat.EEEE(
      Localizations.localeOf(context).toLanguageTag(),
    );
    // 0 is Sunday.
    final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    return _TargetsCard(
      title: l10n.targetsWeek,
      children: [
        for (var i = 0; i < _weekdays.length; i++)
          if ((first + 6 + i) % 7 + 1 case final weekday)
            Row(
              children: [
                // 1 January 2024 was a Monday.
                Expanded(child: Text(names.format(DateTime(2024, 1, weekday)))),
                const SizedBox(width: Dimens.spacing12),
                Expanded(
                  child: Semantics(
                    identifier: 'targets-weekday-$weekday',
                    container: true,
                    child: DropdownButton<TargetDayType>(
                      value: _typeOf(weekday),
                      isExpanded: true,
                      underline: const SizedBox.shrink(),
                      items: [
                        for (final type in TargetDayType.values)
                          if (type == TargetDayType.standard ||
                              _enabled.contains(type))
                            DropdownMenuItem(
                              value: type,
                              child: Text(
                                type.shortLabel(l10n),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      ],
                      onChanged: (type) =>
                          setState(() => _schedule[weekday] = type!),
                    ),
                  ),
                ),
              ],
            ),
        const SizedBox(height: Dimens.spacing8),
        Text(
          l10n.targetsWeekHelp,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TargetsCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _TargetsCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark
        ? AppPalette.dark
        : AppPalette.light;
    return AppCard(
      padding: const EdgeInsets.all(Dimens.spacing16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              color: palette.textStrong,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Dimens.spacing8),
          ...children,
        ],
      ),
    );
  }
}
