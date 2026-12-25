import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/data/repository/config_repository.dart';
import 'package:opennutritracker/core/domain/entity/body_weight_unit_entity.dart';
import 'package:opennutritracker/core/domain/entity/weight_log_entity.dart';
import 'package:opennutritracker/core/domain/usecase/add_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/delete_weight_log_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_weight_log_usecase.dart';
import 'package:opennutritracker/core/utils/calc/calendar_day_calc.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/reload_diary_and_trends.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_format.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/body_weight_input.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/weight_trend_chart.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/undo.dart';

/// Screen for browsing and adding weight log entries.
///
/// Renders a 30-day trend chart above the date-sorted list of readings.
/// The list remains the source of truth — the chart is a complementary
/// visualisation. When the user has logged fewer than two days the chart
/// area gives way to a gentle nudge to log more data, because a single
/// point doesn't yet describe a trend.
///
/// Dependencies are resolved from the locator by default; the optional
/// constructor parameters exist so widget tests can inject fakes without
/// standing up the whole DI graph.
class WeightHistoryScreen extends StatefulWidget {
  final GetWeightLogUsecase? getUsecase;
  final AddWeightLogUsecase? addUsecase;
  final DeleteWeightLogUsecase? deleteUsecase;
  final ConfigRepository? configRepository;
  final GetUserUsecase? getUserUsecase;

  const WeightHistoryScreen({
    super.key,
    this.getUsecase,
    this.addUsecase,
    this.deleteUsecase,
    this.configRepository,
    this.getUserUsecase,
  });

  @override
  State<WeightHistoryScreen> createState() => _WeightHistoryScreenState();
}

class _WeightHistoryScreenState extends State<WeightHistoryScreen>
    with OffersUndo {
  late final GetWeightLogUsecase _getUsecase =
      widget.getUsecase ?? locator<GetWeightLogUsecase>();
  late final AddWeightLogUsecase _addUsecase =
      widget.addUsecase ?? locator<AddWeightLogUsecase>();
  late final DeleteWeightLogUsecase _deleteUsecase =
      widget.deleteUsecase ?? locator<DeleteWeightLogUsecase>();
  late final ConfigRepository _configRepository =
      widget.configRepository ?? locator<ConfigRepository>();
  // Optional in tests so the harness doesn't need to register the
  // user usecase in the locator just to render the chart.
  late final GetUserUsecase? _getUserUsecase =
      widget.getUserUsecase ??
      (locator.isRegistered<GetUserUsecase>()
          ? locator<GetUserUsecase>()
          : null);

  bool _loading = true;
  BodyWeightUnit _bodyWeightUnit = BodyWeightUnit.kg;
  List<WeightLogEntity> _entries = const [];
  // Loaded once at mount time so the chart can draw a dashed reference
  // line for the user's #119 target weight. Null when unset.
  double? _targetWeightKg;
  // The profile's current weight, which Add entry starts from (#1367).
  double? _profileWeightKg;
  _ChartRange _selectedRange = _ChartRange.days30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await _configRepository.getConfig();
    final unit = config.bodyWeightUnit;
    final entries = await _getUsecase.getAllEntries();
    // Newest first so the most recent reading sits at the top.
    entries.sort((a, b) => b.date.compareTo(a.date));
    final user = await _getUserUsecase?.getUserData();
    if (!mounted) return;
    setState(() {
      _bodyWeightUnit = unit;
      _entries = entries;
      _targetWeightKg = user?.targetWeightKg;
      _profileWeightKg = user?.weightKG;
      _loading = false;
    });
  }

  int _calculateWindowDays() {
    switch (_selectedRange) {
      case _ChartRange.days30:
        return 30;
      case _ChartRange.days60:
        return 60;
      case _ChartRange.days180:
        return 180;
      case _ChartRange.days365:
        return 365;
      case _ChartRange.all:
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final nonFutureEntries = _entries
            .where((e) => !e.date.isAfter(today))
            .toList();
        if (nonFutureEntries.isEmpty) {
          return 30;
        }
        final oldestDate = nonFutureEntries
            .map((e) => e.date)
            .reduce((a, b) => a.isBefore(b) ? a : b);
        // Calendar days, not elapsed 24-hour spans: across a spring-forward
        // `difference().inDays` comes out one short and the chart window
        // would start the day after the oldest entry (#1207).
        final diffDays = CalendarDayCalc.daysBetween(oldestDate, today) + 1;
        return diffDays < 30 ? 30 : diffDays;
    }
  }

  Widget _buildRangeSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Semantics(
            identifier: 'weight-history-range-selector',
            child: SegmentedButton<_ChartRange>(
              showSelectedIcon: false,
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: [
                const ButtonSegment(
                  value: _ChartRange.days30,
                  label: Text('30d'),
                ),
                const ButtonSegment(
                  value: _ChartRange.days60,
                  label: Text('60d'),
                ),
                const ButtonSegment(
                  value: _ChartRange.days180,
                  label: Text('180d'),
                ),
                const ButtonSegment(
                  value: _ChartRange.days365,
                  label: Text('365d'),
                ),
                ButtonSegment(
                  value: _ChartRange.all,
                  label: Text(S.of(context).allItemsLabel),
                ),
              ],
              selected: {_selectedRange},
              onSelectionChanged: (set) {
                setState(() {
                  _selectedRange = set.first;
                });
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context).profileWeightHistoryTitle)),
      floatingActionButton: Semantics(
        identifier: 'weight-history-add',
        child: FloatingActionButton.extended(
          onPressed: _onAddEntry,
          icon: const Icon(Icons.add),
          label: Text(S.of(context).weightHistoryAddEntry),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  S.of(context).weightHistoryNoEntries,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: _entries.length + 1,
              separatorBuilder: (context, index) {
                // No divider between the chart card and the first list tile.
                if (index == 0) return const SizedBox.shrink();
                return const Divider(height: 1);
              },
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRangeSelector(),
                      WeightTrendChart(
                        entries: _entries,
                        bodyWeightUnit: _bodyWeightUnit,
                        targetWeightKg: _targetWeightKg,
                        windowDays: _calculateWindowDays(),
                      ),
                    ],
                  );
                }
                return _buildEntryTile(_entries[index - 1]);
              },
            ),
    );
  }

  Widget _buildEntryTile(WeightLogEntity entry) {
    final displayStr = formatBodyWeight(
      entry.weightKg,
      _bodyWeightUnit,
      kgLabel: S.of(context).kgLabel,
      lbLabel: S.of(context).lbsLabel,
      stLabel: S.of(context).stLabel,
    );
    final dateLabel = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(entry.date);

    // PhysiqueOS seam: S12 — a reading can be corrected, and a deleted one
    // brought back.
    final day = entry.filedDay ?? entry.date;
    return ListTile(
      onTap: () => _onEdit(entry),
      title: Text(displayStr),
      subtitle: Text(
        entry.note?.isNotEmpty == true
            ? '$dateLabel  •  ${entry.note}'
            : dateLabel,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            identifier: 'weight-history-edit-${day.toParsedDay()}',
            child: IconButton(
              tooltip: S.of(context).editItemDialogTitle,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _onEdit(entry),
            ),
          ),
          Semantics(
            identifier: 'weight-history-delete-${day.toParsedDay()}',
            child: IconButton(
              tooltip: S.of(context).dialogDeleteLabel,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _onDelete(entry),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onAddEntry() async {
    // The profile weight is the current one: a reading for today updates
    // it, and so does editing it on the profile. A fixed 70 kg here
    // contradicted the profile on every log that had no entries (#1367).
    final initialWeightKg =
        _profileWeightKg ??
        (_entries.isNotEmpty ? _entries.first.weightKg : 70.0);
    final result = await showDialog<_NewWeightEntry>(
      context: context,
      builder: (context) => _AddWeightEntryDialog(
        initialDate: DateTime.now(),
        initialWeightKg: initialWeightKg,
        bodyWeightUnit: _bodyWeightUnit,
      ),
    );
    if (result == null) return;
    await _store(result);
  }

  Future<void> _onEdit(WeightLogEntity entry) async {
    final day = entry.filedDay ?? entry.date;
    final result = await showDialog<_NewWeightEntry>(
      context: context,
      builder: (context) => _AddWeightEntryDialog(
        isEdit: true,
        initialDate: day,
        initialWeightKg: entry.weightKg,
        initialNote: entry.note,
        bodyWeightUnit: _bodyWeightUnit,
      ),
    );
    if (result == null) return;
    if (DateUtils.isSameDay(result.date, day)) return _store(result);
    // A day has one reading: the one that is there gives way.
    final replaced = _entries
        .where(
          (other) =>
              DateUtils.isSameDay(other.filedDay ?? other.date, result.date),
        )
        .firstOrNull;
    await _store(result, movedFrom: entry);
    if (replaced == null || !mounted) return;
    offerUndo(S.of(context).itemDeletedSnackbar, () async {
      await _store(_NewWeightEntry.of(replaced));
      await _store(_NewWeightEntry.of(entry));
    });
  }

  Future<void> _store(
    _NewWeightEntry result, {
    WeightLogEntity? movedFrom,
  }) async {
    await _addUsecase.addEntry(
      WeightLogEntity(
        date: DateTime(result.date.year, result.date.month, result.date.day),
        weightKg: result.weightKg,
        note: result.note,
      ),
    );
    if (movedFrom != null) await _deleteUsecase.deleteEntry(movedFrom);
    await _load();
    if (movedFrom != null) await _goBackFrom(movedFrom);
    // PhysiqueOS seam: S12 — a reading for today also changed the profile's
    // weight, and with it the goal. Home, the profile and the day's goal
    // follow, as after the app's other weight dialogs.
    final user = await _getUserUsecase?.getUserData();
    if (user != null) await locator<ProfileBloc>().updateUser(user);
    reloadDiaryAndTrends();
  }

  /// PhysiqueOS seam: S12 — when today's reading is taken away, the profile's
  /// weight, and with it the goal, goes back to the reading before it. A
  /// weight set since then stays.
  Future<void> _goBackFrom(WeightLogEntity removed) async {
    final today = DateTime.now().toParsedDay();
    if ((removed.filedDay ?? removed.date).toParsedDay() != today) return;
    // Newest first.
    final before = _entries
        .where((e) => (e.filedDay ?? e.date).toParsedDay().compareTo(today) < 0)
        .firstOrNull;
    final user = await _getUserUsecase?.getUserData();
    if (before == null || user == null || user.weightKG != removed.weightKg) {
      return;
    }
    user.weightKG = before.weightKg;
    await locator<ProfileBloc>().updateUser(user);
    if (mounted) setState(() => _profileWeightKg = before.weightKg);
  }

  Future<void> _onDelete(WeightLogEntity entry) async {
    await _deleteUsecase.deleteEntry(entry);
    await _load();
    await _goBackFrom(entry);
    reloadDiaryAndTrends();
    if (!mounted) return;
    offerUndo(
      S.of(context).itemDeletedSnackbar,
      () => _store(_NewWeightEntry.of(entry)),
    );
  }
}

class _NewWeightEntry {
  final DateTime date;
  final double weightKg;
  final String? note;

  _NewWeightEntry({required this.date, required this.weightKg, this.note});

  _NewWeightEntry.of(WeightLogEntity entry)
    : this(
        date: entry.filedDay ?? entry.date,
        weightKg: entry.weightKg,
        note: entry.note,
      );
}

class _AddWeightEntryDialog extends StatefulWidget {
  final bool isEdit;
  final DateTime initialDate;
  final double initialWeightKg;
  final String? initialNote;
  final BodyWeightUnit bodyWeightUnit;

  const _AddWeightEntryDialog({
    this.isEdit = false,
    required this.initialDate,
    required this.initialWeightKg,
    this.initialNote,
    required this.bodyWeightUnit,
  });

  @override
  State<_AddWeightEntryDialog> createState() => _AddWeightEntryDialogState();
}

class _AddWeightEntryDialogState extends State<_AddWeightEntryDialog> {
  late DateTime _date;
  late TextEditingController _noteController;

  // The kg value from BodyWeightInput; null means invalid / empty.
  double? _weightKg;

  @override
  void initState() {
    super.initState();
    _date = widget.initialDate;
    _weightKg = widget.initialWeightKg;
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  void _submit() {
    final kg = _weightKg;
    if (kg == null || kg <= 0) return;
    final note = _noteController.text.trim();
    Navigator.of(context).pop(
      _NewWeightEntry(
        date: _date,
        weightKg: kg,
        note: note.isEmpty ? null : note,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(_date);

    return AlertDialog(
      title: Text(
        widget.isEdit
            ? S.of(context).editItemDialogTitle
            : S.of(context).weightHistoryAddEntry,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text(S.of(context).weightHistoryDateLabel),
              subtitle: Text(dateLabel),
              onTap: _pickDate,
            ),
            BodyWeightInput(
              initialKg: widget.initialWeightKg,
              unit: widget.bodyWeightUnit,
              identifierPrefix: 'weight-history',
              autofocus: true,
              onChangedKg: (kg) => setState(() => _weightKg = kg),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: S.of(context).weightHistoryNoteLabel,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(S.of(context).dialogCancelLabel),
        ),
        TextButton(
          onPressed: (_weightKg ?? 0) > 0 ? _submit : null,
          child: Text(S.of(context).dialogOKLabel),
        ),
      ],
    );
  }
}

enum _ChartRange { days30, days60, days180, days365, all }
