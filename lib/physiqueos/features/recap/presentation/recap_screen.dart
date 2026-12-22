// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_reminder.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/recap_service.dart';
import 'package:opennutritracker/physiqueos/features/recap/domain/weekly_recap.dart';
import 'package:opennutritracker/physiqueos/features/recap/presentation/recap_picture.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';
import 'package:share_plus/share_plus.dart';

/// Makes a picture of a week, and hands it to the phone's share sheet. Nothing
/// is posted by the app.
class RecapScreen extends StatefulWidget {
  final SharePlus? sharePlus;

  /// Returns null when the user picked none.
  final Future<XFile?> Function()? pickPhoto;

  const RecapScreen({super.key, this.sharePlus, this.pickPhoto});

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RecapScreen()));

  @override
  State<RecapScreen> createState() => _RecapScreenState();
}

typedef _Week = ({
  WeeklyRecap recap,
  DateTime today,
  LiftUnit unit,
  bool usesFluidOunces,
});

class _RecapScreenState extends State<RecapScreen> {
  static final _log = Logger('RecapScreen');

  final _picture = GlobalKey();
  final _shareButton = GlobalKey();

  /// Null for the latest: this week on its Sunday, the last one before.
  DateTime? _monday;
  RecapTemplate _template = RecapTemplate.training;
  RecapFormat _format = RecapFormat.story;
  RecapStyle _style = RecapStyle.dark;
  bool _showWeight = true;
  final List<ImageProvider?> _photos = [null, null];
  bool _isSharing = false;
  bool? _reminds;

  @override
  void initState() {
    super.initState();
    _readReminder();
  }

  Future<void> _readReminder() async {
    if (!locator.isRegistered<RecapReminder>()) return;
    try {
      final reminds = await locator<RecapReminder>().isEnabled();
      if (mounted) setState(() => _reminds = reminds);
    } on Object catch (e, stack) {
      _log.warning('Could not read the reminder', e, stack);
    }
  }

  Future<_Week> _load() async {
    final service = locator<RecapService>();
    final today = await service.today();
    final config = await locator<GetConfigUsecase>().getConfig();
    final day =
        _monday ??
        (today.weekday == DateTime.sunday
            ? today
            : DateTime(today.year, today.month, today.day - 7));
    return (
      recap: await service.weekOf(day),
      today: today,
      unit: LiftUnit.of(config),
      usesFluidOunces: config.usesImperialFoodUnits,
    );
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _setReminder(bool enabled) async {
    final reminder = locator<RecapReminder>();
    final l10n = physiqueStringsOf(context);
    final denied = S.of(context).notificationsPermissionDeniedSnack;
    try {
      if (!enabled) {
        await reminder.disable();
      } else if (!await reminder.enable(l10n)) {
        return _show(denied);
      }
      if (mounted) setState(() => _reminds = enabled);
    } on Object catch (e, stack) {
      _log.warning('Could not change the reminder', e, stack);
      _show(l10n.physiqueLoadError);
    }
  }

  /// Keeps the photo in memory only, and deletes the copy the picker made.
  Future<void> _pick(int index) async {
    final failed = physiqueStringsOf(context).recapPhotoFailed;
    try {
      final pick =
          widget.pickPhoto ??
          () => ImagePicker().pickImage(source: ImageSource.gallery);
      final file = await pick();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      await deletePickedCopy(file.path);
      final photo = ResizeImage(MemoryImage(bytes), width: 1080);
      if (!mounted) return;
      Object? error;
      await precacheImage(photo, context, onError: (e, _) => error = e);
      if (error != null) return _show(failed);
      if (mounted) setState(() => _photos[index] = photo);
    } on Object catch (e, stack) {
      _log.warning('Could not open a photo', e, stack);
      _show(failed);
    }
  }

  Future<void> _share(WeeklyRecap recap) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    final failed = physiqueStringsOf(context).recapShareFailed;
    try {
      final week = DayBoundaryCalc.dayKeyOf(recap.monday, null);
      await sharePicture(
        _picture,
        name: 'physiqueos-$week-${_template.name}-${_format.name}',
        button: _shareButton,
        sharePlus: widget.sharePlus,
      );
    } on Object catch (e, stack) {
      _log.warning('Could not share a recap', e, stack);
      _show(failed);
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  void _moveTo(DateTime monday, int weeks) => setState(
    () => _monday = DateTime(monday.year, monday.month, monday.day + 7 * weeks),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(physiqueStringsOf(context).recap)),
    body: SafeArea(
      child: LoadOrRetry(
        key: ValueKey(_monday),
        load: _load,
        builder: (context, week, _) => _page(context, week),
      ),
    ),
  );

  Widget _page(BuildContext context, _Week week) {
    final l10n = physiqueStringsOf(context);
    final recap = week.recap;
    final missing = recap.isEmpty
        ? l10n.recapNothing
        : switch (_template) {
            RecapTemplate.training when recap.workouts == 0 =>
              l10n.recapNoWorkouts,
            RecapTemplate.nutrition when recap.report.food == null =>
              l10n.recapNoFood,
            _ => null,
          };
    return Column(
      children: [
        Expanded(
          // Not a ListView: that would drop the picture when scrolled away.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Dimens.spacing16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing12,
              children: [
                _weeks(context, week),
                _chips(
                  'template',
                  RecapTemplate.values,
                  _template,
                  {
                    RecapTemplate.training: l10n.recapTraining,
                    RecapTemplate.nutrition: l10n.recapNutrition,
                    RecapTemplate.complete: l10n.recapComplete,
                  },
                  (template) => _template = template,
                ),
                if (missing != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: Dimens.spacing24,
                    ),
                    child: Text(missing, textAlign: TextAlign.center),
                  )
                else ...[
                  _preview(week),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: Dimens.spacing24,
                    children: [
                      _chips(
                        'format',
                        RecapFormat.values,
                        _format,
                        {
                          RecapFormat.story: l10n.recapStory,
                          RecapFormat.post: l10n.recapPost,
                        },
                        (format) => _format = format,
                      ),
                      _chips('style', RecapStyle.values, _style, {
                        RecapStyle.dark: l10n.recapDark,
                        RecapStyle.light: l10n.recapLight,
                      }, (style) => _style = style),
                    ],
                  ),
                  if (_template == RecapTemplate.complete)
                    ..._completeOptions(context, recap),
                ],
                if (_reminds case final reminds?)
                  Semantics(
                    identifier: 'recap-reminder',
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.recapReminder),
                      value: reminds,
                      onChanged: _setReminder,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (missing == null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing16,
              Dimens.spacing8,
              Dimens.spacing16,
              Dimens.spacing16,
            ),
            child: Semantics(
              identifier: 'recap-share',
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: _shareButton,
                  onPressed: _isSharing ? null : () => _share(recap),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: Text(l10n.recapShare),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _weeks(BuildContext context, _Week week) {
    final l10n = physiqueStringsOf(context);
    final monday = week.recap.monday;
    final isThisWeek = monday == mondayOf(week.today);
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          children: [
            Semantics(
              identifier: 'recap-previous',
              child: IconButton(
                tooltip: l10n.recapPrevious,
                onPressed: () => _moveTo(monday, -1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
            ),
            Expanded(
              child: Text(
                recapWeekLabel(context, monday),
                style: text.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
            Semantics(
              identifier: 'recap-next',
              child: IconButton(
                tooltip: l10n.recapNext,
                onPressed: isThisWeek ? null : () => _moveTo(monday, 1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ),
          ],
        ),
        if (isThisWeek)
          Text(
            l10n.recapSoFar,
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
      ],
    );
  }

  Widget _chips<T extends Enum>(
    String id,
    List<T> values,
    T selected,
    Map<T, String> labels,
    void Function(T value) select,
  ) => Wrap(
    alignment: WrapAlignment.center,
    spacing: Dimens.spacing8,
    children: [
      for (final value in values)
        Semantics(
          identifier: 'recap-$id-${value.name}',
          child: ChoiceChip(
            label: Text(labels[value]!),
            selected: value == selected,
            onSelected: (_) => setState(() => select(value)),
          ),
        ),
    ],
  );

  Widget _preview(_Week week) => Semantics(
    identifier: 'recap-preview',
    child: SizedBox(
      height: _format == RecapFormat.story ? 480 : 340,
      child: FittedBox(
        // The edge is the preview's: it is not in the shared picture.
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(48)),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(48),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
              width: 4,
            ),
          ),
          child: RepaintBoundary(
            key: _picture,
            child: RecapPicture(
              recap: week.recap,
              template: _template,
              format: _format,
              style: _style,
              weightUnit: week.unit,
              usesFluidOunces: week.usesFluidOunces,
              showWeight: _showWeight,
              photos: _photos.nonNulls.toList(),
            ),
          ),
        ),
      ),
    ),
  );

  List<Widget> _completeOptions(BuildContext context, WeeklyRecap recap) {
    final l10n = physiqueStringsOf(context);
    return [
      if (recap.report.weightKg != null)
        Semantics(
          identifier: 'recap-weight',
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.recapShowWeight),
            value: _showWeight,
            onChanged: (show) => setState(() => _showWeight = show),
          ),
        ),
      for (final (i, photo) in _photos.indexed)
        Semantics(
          identifier: 'recap-photo-${i + 1}',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: photo == null
                ? const Icon(Icons.add_photo_alternate_rounded)
                : ClipRRect(
                    borderRadius: Dimens.borderRadiusM,
                    child: Image(
                      image: photo,
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
            title: Text(i == 0 ? l10n.recapPhotoFirst : l10n.recapPhotoSecond),
            trailing: photo == null
                ? null
                : IconButton(
                    tooltip: l10n.recapPhotoRemove,
                    onPressed: () => setState(() => _photos[i] = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
            onTap: () => _pick(i),
          ),
        ),
      Text(l10n.recapPhotosHint, style: Theme.of(context).textTheme.bodySmall),
    ];
  }
}
