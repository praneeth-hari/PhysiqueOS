// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_ce/hive.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/presentation/number_wheel.dart';
import 'package:opennutritracker/physiqueos/core/presentation/slide_action.dart';
import 'package:opennutritracker/physiqueos/core/sound/app_sounds.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/core/theme/physique_theme.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/aeri_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/music_player.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/music_bar.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_panel.dart';
import 'package:opennutritracker/physiqueos/features/music/presentation/youtube_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/data/exercise_library.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/barbell.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/exercise.dart';
import 'package:opennutritracker/physiqueos/features/workouts/domain/workout.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercise_history_screen.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/exercises_editor.dart';
import 'package:opennutritracker/physiqueos/features/workouts/presentation/workout_labels.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Which set of which exercise.
typedef _Place = ({int exercise, int set});

/// A running workout, one set at a time, with all of its sets to edit below.
class LiveWorkout extends StatefulWidget {
  /// When the workout began: a rest goes on when the user comes back to it.
  final DateTime? start;
  final List<SessionExercise> initial;
  final LiftUnit unit;

  /// What was done last time, by exercise id.
  final Map<String, List<WorkoutSet>> last;
  final void Function(List<SessionExercise> exercises) onChanged;
  final VoidCallback onFinish;

  /// Above everything else, for the exercises as they are now.
  final Widget? Function(List<SessionExercise> exercises)? header;

  const LiveWorkout({
    super.key,
    this.start,
    required this.initial,
    required this.unit,
    required this.last,
    required this.onChanged,
    required this.onFinish,
    this.header,
  });

  @override
  State<LiveWorkout> createState() => _LiveWorkoutState();
}

class _LiveWorkoutState extends State<LiveWorkout> {
  static const _restKey = 'restSeconds';

  /// Kept from one workout to the next, for this phone.
  static var _restSeconds = 90;

  /// The rest that runs, to go on with after the page was closed.
  static ({DateTime start, DateTime since})? _running;

  late var _exercises = widget.initial;

  /// Of [_exercises] changed here, for the list below to start anew from.
  int _revision = 0;

  /// The set the user went to. Null for the first that is not done.
  _Place? _chosen;

  /// What the wheels say, for the set [_draftOf].
  Object? _draftOf;
  double? _weightKg;
  int _count = 0;

  DateTime? _restSince;
  Timer? _restTimer;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRest());
    if (_running case final running? when running.start == widget.start) {
      _restSince = running.since;
      if (_restLeft > 0) {
        _tick();
      } else {
        _stopRest();
      }
    }
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    super.dispose();
  }

  static Future<void> _withStore(
    Future<void> Function(Box<String> settings) action,
  ) async {
    if (!locator.isRegistered<PhysiqueStore>()) return;
    try {
      await locator<PhysiqueStore>().run((boxes) => action(boxes.global));
    } on Object catch (e, stack) {
      Logger('LiveWorkout').warning('Could not keep the rest', e, stack);
    }
  }

  Future<void> _loadRest() {
    final before = _restSeconds;
    return _withStore((settings) async {
      final stored = int.tryParse(settings.get(_restKey) ?? '');
      // Not over a change the user just made.
      if (stored == null || !mounted || _restSeconds != before) return;
      setState(() => _restSeconds = stored.clamp(15, 600));
    });
  }

  static int _setsOf(List<SessionExercise> exercises) =>
      exercises.map((exercise) => exercise.sets.length).sum;

  static int _doneOf(List<SessionExercise> exercises) => exercises
      .map((exercise) => exercise.sets.where((set) => set.isDone).length)
      .sum;

  WorkoutSet? _setAt(_Place place) => _exercises
      .elementAtOrNull(place.exercise)
      ?.sets
      .elementAtOrNull(place.set);

  /// The next set to do from exercise [from] on, then from the start.
  _Place? _nextFrom(int from) {
    final count = _exercises.length;
    for (var step = 0; step < count; step++) {
      final exercise = (from + step) % count;
      final set = _exercises[exercise].sets.indexWhere((set) => !set.isDone);
      if (set >= 0) return (exercise: exercise, set: set);
    }
    return null;
  }

  /// [place] after the exercises got another order.
  _Place? _follow(_Place? place, List<SessionExercise> exercises) {
    if (place == null || exercises.length != _exercises.length) return null;
    String idAt(List<SessionExercise> of, int index) => of[index].exercise.id;
    final id = idAt(_exercises, place.exercise);
    if (idAt(exercises, place.exercise) == id) return place;
    final moved = exercises.indexWhere((entry) => entry.exercise.id == id);
    // Gone when another exercise took its place.
    return moved < 0 ? null : (exercise: moved, set: place.set);
  }

  void _edited(List<SessionExercise> exercises) {
    // Not a done set that was put back.
    final hasOneMore =
        _doneOf(exercises) > _doneOf(_exercises) &&
        _setsOf(exercises) == _setsOf(_exercises);
    setState(() {
      _chosen = _follow(_chosen, exercises);
      _exercises = exercises;
      if (hasOneMore) {
        // Ticked in the list: on to the next one here too.
        _chosen = _nextFrom(_chosen?.exercise ?? 0);
        _rest();
      }
    });
    widget.onChanged(exercises);
  }

  void _setDone(_Place place) {
    final exercise = _exercises[place.exercise];
    final wasDone = exercise.sets[place.set].isDone;
    final set = exercise.sets[place.set].copyWith(
      weightKg: () => _weightKg == 0 ? null : _weightKg,
      count: () => _count,
      isDone: true,
    );
    setState(() {
      _exercises = [
        for (final (index, exercise) in _exercises.indexed)
          index != place.exercise
              ? exercise
              : exercise.withSets([...exercise.sets]..[place.set] = set),
      ];
      _revision++;
      _chosen = _nextFrom(place.exercise);
      if (!wasDone) _rest();
    });
    if (!wasDone) AppSounds.instance?.play(AppSound.setDone);
    widget.onChanged(_exercises);
  }

  /// The lengths of a rest that take one tap.
  static const _rests = [60, 90, 120];

  void _stopRest() {
    _restTimer?.cancel();
    _restSince = null;
    _running = null;
  }

  /// After a set, while there is another one to do.
  void _rest() {
    _stopRest();
    if (_nextFrom(0) != null) _countDown();
  }

  void _countDown() {
    _stopRest();
    final since = _restSince = DateTime.now();
    if (widget.start case final start?) {
      _running = (start: start, since: since);
    }
    _tick();
  }

  void _tick() {
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_restLeft <= 0) {
        _stopRest();
        HapticFeedback.heavyImpact();
        AeriPlayer.instance?.duckVolume();
        MusicPlayer.instance?.duckVolume();
        AppSounds.instance?.play(AppSound.workoutDone);
      }
      setState(() {});
    });
  }

  int get _restLeft => switch (_restSince) {
    final since? => _restSeconds - DateTime.now().difference(since).inSeconds,
    null => 0,
  };

  void _changeRest(int seconds) => _setRest(_restSeconds + seconds);

  void _setRest(int seconds) {
    setState(() => _restSeconds = seconds.clamp(15, 600));
    unawaited(
      _withStore((settings) => settings.put(_restKey, '$_restSeconds')),
    );
  }

  /// Puts the wheels where the user most likely wants them.
  void _aim(_Place place) {
    final exercise = _exercises[place.exercise];
    final set = exercise.sets[place.set];
    final aim = (place, exercise.exercise.id, set.weightKg, set.count);
    if (aim == _draftOf) return;
    _draftOf = aim;
    final last = widget.last[exercise.exercise.id] ?? const <WorkoutSet>[];
    final then = last.elementAtOrNull(place.set) ?? last.lastOrNull;
    final before = place.set == 0 ? null : exercise.sets[place.set - 1];
    final same = before != null && before.isDone && !before.isWarmUp
        ? before
        : null;
    _weightKg = exercise.exercise.kind == ExerciseKind.timed
        ? null
        : set.weightKg ??
              same?.weightKg ??
              then?.weightKg ??
              switch (widget.unit) {
                // From the empty bar on.
                _ when !_isBarbell(exercise.exercise) => 0,
                LiftUnit.kg => Barbell.kg.bar,
                LiftUnit.lb => widget.unit.toKg(Barbell.lb.bar),
              };
    _count =
        set.count ??
        then?.count ??
        same?.count ??
        exercise.goal?.from ??
        (exercise.exercise.kind == ExerciseKind.timed ? 30 : 8);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final chosen = _chosen;
    final place = chosen != null && _setAt(chosen) != null
        ? chosen
        : _nextFrom(0);
    if (place != null) _aim(place);
    final hasSets = _exercises.any((exercise) => exercise.sets.isNotEmpty);
    // Typing in the list needs the room.
    final isTyping = MediaQuery.viewInsetsOf(context).bottom != 0;
    final music = switch (MusicPlayer.instance) {
      final player? when player.showsInWorkout.value => MusicBar(player),
      _ => null,
    };
    // On a short screen it scrolls along instead.
    final isMusicPinned = MediaQuery.sizeOf(context).height >= 700;
    return Column(
      children: [
        // Below YouTube's smallest size it may not play at all.
        if (YouTubeStation.instance case final station?
            when !isTyping || isMusicPinned)
          ListenableBuilder(
            listenable: station,
            builder: (context, _) => station.isInWorkout
                ? YouTubePanel(
                    station,
                    onChoose: () =>
                        YouTubeScreen.open(context, station, isChooser: true),
                  )
                : const SizedBox.shrink(),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing16,
              Dimens.spacing8,
              Dimens.spacing16,
              Dimens.spacing16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Dimens.spacing16,
              children: [
                ?widget.header?.call(_exercises),
                if (hasSets) _hero(context, l10n, place),
                if (place != null) ...[
                  _pills(context, l10n, place),
                  _wheels(context, l10n, place),
                ],
                if (!isMusicPinned) ?music,
                if (hasSets)
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.liveAllSets,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ExercisesEditor(
                  key: ValueKey(_revision),
                  initial: _exercises,
                  unit: widget.unit,
                  last: widget.last,
                  canTick: true,
                  onChanged: _edited,
                ),
              ],
            ),
          ),
        ),
        if (isMusicPinned && !isTyping && music != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing16,
              Dimens.spacing8,
              Dimens.spacing16,
              0,
            ),
            child: music,
          ),
        if (hasSets && !isTyping)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Dimens.spacing16,
              Dimens.spacing8,
              Dimens.spacing16,
              Dimens.spacing12,
            ),
            child: place == null
                ? SlideAction(
                    id: 'live-finish',
                    icon: Icons.flag_rounded,
                    label: l10n.liveSlideFinish,
                    onDone: widget.onFinish,
                  )
                : SlideAction(
                    id: 'live-done',
                    icon: Icons.check_rounded,
                    label: _setAt(place)!.isDone
                        ? l10n.liveSlideSave
                        : l10n.liveSlideDone,
                    onDone: () => _setDone(place),
                  ),
          ),
      ],
    );
  }

  Widget _hero(BuildContext context, PhysiqueStrings l10n, _Place? place) {
    final texts = Theme.of(
      context,
    ).textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
    final quiet = texts.bodyMedium?.copyWith(color: const Color(0xFFCFC9C4));
    final total = _exercises.map((exercise) => exercise.sets.length).sum;
    final done = _doneOf(_exercises);
    final left = _restLeft;
    final isResting = _restSince != null && left > 0;
    final ring = SizedBox.square(
      dimension: 132,
      child: CustomPaint(
        painter: _RingPainter(isResting ? left / _restSeconds : done / total),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(
                  isResting
                      ? '${left ~/ 60}:${'${left % 60}'.padLeft(2, '0')}'
                      : '$done',
                  style: texts.headlineLarge,
                ),
                Text(
                  isResting ? l10n.liveRest : l10n.liveSetsDone(total),
                  style: quiet,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Widget button(
      String id,
      IconData icon,
      String label,
      VoidCallback? onTap,
    ) => Semantics(
      identifier: id,
      child: IconButton(
        tooltip: label,
        color: Colors.white,
        disabledColor: Colors.white30,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
    final exercise = place == null ? null : _exercises[place.exercise];
    void go(int index) => setState(
      () => _chosen = (
        exercise: index,
        set: math.max(
          0,
          _exercises[index].sets.indexWhere((set) => !set.isDone),
        ),
      ),
    );
    // Those without a set have nothing to do here.
    final open = [
      for (final (index, exercise) in _exercises.indexed)
        if (exercise.sets.isNotEmpty) index,
    ];
    final at = place == null ? -1 : open.indexOf(place.exercise);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (exercise == null)
          Text(l10n.weekDone, style: texts.titleLarge)
        else ...[
          Semantics(
            identifier: 'live-exercise',
            button: true,
            child: InkWell(
              onTap: () =>
                  ExerciseHistoryScreen.open(context, exercise.exercise),
              child: Text(exercise.exercise.name, style: texts.titleLarge),
            ),
          ),
          Text(l10n.liveExercise(at + 1, open.length), style: quiet),
          if (exercise.goal case final goal?)
            Text(
              l10n.gymGoal(goal.label(l10n, exercise.exercise.kind)),
              style: quiet,
            ),
          if (widget.last[exercise.exercise.id]?.elementAtOrNull(place!.set)
              case final last? when last.count != null)
            Text(
              l10n.liveLast(
                describeSet(context, widget.unit, exercise.exercise.kind, last),
              ),
              style: quiet,
            ),
        ],
        if (isResting)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              button(
                'live-rest-less',
                Icons.remove_rounded,
                l10n.liveRestLess,
                () => _changeRest(-15),
              ),
              Text('15 s', style: quiet),
              button(
                'live-rest-more',
                Icons.add_rounded,
                l10n.liveRestMore,
                () => _changeRest(15),
              ),
            ],
          )
        else if (at >= 0 && open.length > 1)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              button(
                'live-previous',
                Icons.arrow_back_rounded,
                l10n.livePrevious,
                at == 0 ? null : () => go(open[at - 1]),
              ),
              button(
                'live-next',
                Icons.arrow_forward_rounded,
                l10n.liveNext,
                at == open.length - 1 ? null : () => go(open[at + 1]),
              ),
            ],
          ),
      ],
    );
    // A length, while it counts down, or the way to start it.
    final restChoices = Wrap(
      spacing: Dimens.spacing8,
      runSpacing: Dimens.spacing8,
      children: [
        if (isResting) ...[
          for (final seconds in _rests)
            Semantics(
              identifier: 'live-rest-$seconds',
              selected: seconds == _restSeconds,
              button: true,
              child: _restButton(
                l10n.liveRestSeconds(seconds),
                isChosen: seconds == _restSeconds,
                onTap: () {
                  _setRest(seconds);
                  setState(_countDown);
                },
              ),
            ),
          Semantics(
            identifier: 'live-rest-stop',
            child: _restButton(
              l10n.liveRestStop,
              onTap: () => setState(_stopRest),
            ),
          ),
        ] else
          Semantics(
            identifier: 'live-rest-start',
            child: _restButton(
              l10n.liveRestStart,
              icon: Icons.timer_outlined,
              onTap: () => setState(_countDown),
            ),
          ),
      ],
    );
    final isWide = MediaQuery.textScalerOf(context).scale(10) <= 13;
    return Material(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
        side: BorderSide(
          color: PhysiqueOSColors.training.withValues(alpha: 0.25),
        ),
      ),
      child: Ink(
        decoration: trainingGlow,
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimens.spacing12,
          children: [
            if (isWide)
              Row(
                spacing: Dimens.spacing16,
                children: [
                  ring,
                  Expanded(child: words),
                ],
              )
            else ...[
              ring,
              words,
            ],
            restChoices,
          ],
        ),
      ),
    );
  }

  Widget _restButton(
    String label, {
    required VoidCallback onTap,
    IconData? icon,
    bool isChosen = false,
  }) => OutlinedButton.icon(
    style: OutlinedButton.styleFrom(
      foregroundColor: isChosen ? Colors.black : Colors.white,
      backgroundColor: isChosen ? PhysiqueOSColors.training : null,
      side: BorderSide(
        color: isChosen ? PhysiqueOSColors.training : Colors.white30,
      ),
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
    ),
    onPressed: onTap,
    icon: icon == null ? null : Icon(icon, size: 18),
    label: Text(label),
  );

  Widget _pills(BuildContext context, PhysiqueStrings l10n, _Place place) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Wrap(
      spacing: Dimens.spacing8,
      runSpacing: Dimens.spacing8,
      children: [
        for (final (index, set) in _exercises[place.exercise].sets.indexed)
          Semantics(
            identifier: 'live-set-${index + 1}',
            selected: index == place.set,
            button: true,
            child: Material(
              color: index == place.set ? scheme.onSurface : scheme.surface,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => setState(
                  () => _chosen = (exercise: place.exercise, set: index),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 48,
                    minWidth: 72,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Dimens.spacing12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: Dimens.spacing4,
                      children: [
                        if (set.isDone || set.isWarmUp)
                          Icon(
                            set.isDone
                                ? Icons.check_rounded
                                : Icons.local_fire_department_rounded,
                            size: 18,
                            color: index == place.set
                                ? const Color(0xFFB34700)
                                : PhysiqueOSColors.training,
                            semanticLabel: set.isDone
                                ? l10n.gymSetDone
                                : l10n.gymWarmUp,
                          ),
                        Text(
                          l10n.liveSet(index + 1),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: index == place.set
                                ? scheme.surface
                                : scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _wheels(BuildContext context, PhysiqueStrings l10n, _Place place) {
    final exercise = _exercises[place.exercise].exercise;
    final isTimed = exercise.kind == ExerciseKind.timed;
    final unit = widget.unit.label(context);
    final isBarbell = _isBarbell(exercise);
    final step = switch ((widget.unit, isBarbell)) {
      (LiftUnit.kg, true) => 2.5,
      (LiftUnit.kg, false) => 1.0,
      (LiftUnit.lb, true) => 5.0,
      (LiftUnit.lb, false) => 2.5,
    };
    final weight = widget.unit.fromKg(_weightKg ?? 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: Dimens.spacing12,
      children: [
        Row(
          spacing: Dimens.spacing8,
          children: [
            if (!isTimed)
              Expanded(
                child: NumberWheel(
                  key: ValueKey(('weight', _draftOf, step)),
                  id: 'live-weight',
                  title: exercise.kind == ExerciseKind.bodyweight
                      ? l10n.gymAddedWeight(unit)
                      : l10n.liveWeight,
                  from: 0,
                  to: widget.unit == LiftUnit.kg ? 500 : 1100,
                  step: step,
                  initial: weight,
                  label: (value) => '${formatNumber(value)} $unit',
                  onChanged: (value) =>
                      setState(() => _weightKg = widget.unit.toKg(value)),
                ),
              ),
            Expanded(
              child: NumberWheel(
                key: ValueKey(('count', _draftOf)),
                id: 'live-count',
                title: isTimed ? l10n.gymSeconds : l10n.gymReps,
                from: isTimed ? 5 : 1,
                to: isTimed ? 900 : 100,
                step: isTimed ? 5 : 1,
                initial: _count.toDouble(),
                label: (value) => '${value.round()}',
                onChanged: (value) => _count = value.round(),
              ),
            ),
          ],
        ),
        if (isBarbell) _Plates(weight: weight, unit: widget.unit),
      ],
    );
  }
}

/// The ground of the dark cards about training: a warm light from below.
const trainingGlow = BoxDecoration(
  gradient: RadialGradient(
    center: Alignment(-0.7, 1.3),
    radius: 1.5,
    colors: [Color(0xFF5A2604), Color(0xFF1C0F07), Color(0xFF0F0A08)],
    stops: [0, 0.6, 1],
  ),
);

/// Whether [exercise] is done with a long bar and plates. Knows those of the
/// library once it has been read.
bool _isBarbell(Exercise exercise) =>
    exercise.kind == ExerciseKind.weighted &&
    (builtInBarbellIds.contains(exercise.id) ||
        ExerciseLibraryLoader.loaded
                ?.guideOf(exercise)
                ?.equipment
                ?.toLowerCase() ==
            'barbell');

/// The bar as it is loaded for [weight]. Nothing where no plates make it.
class _Plates extends StatelessWidget {
  final double weight;
  final LiftUnit unit;

  const _Plates({required this.weight, required this.unit});

  static const _colors = [
    Color(0xFF2F74D0),
    Color(0xFFE0A100),
    Color(0xFF2E9E57),
    Color(0xFFD9DCE2),
    Color(0xFFD8453B),
    Color(0xFF8A9099),
  ];

  @override
  Widget build(BuildContext context) {
    final barbell = unit == LiftUnit.kg ? Barbell.kg : Barbell.lb;
    final side = barbell.eachSide(weight);
    if (side == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final label = unit.label(context);
    final bar = '${formatNumber(barbell.bar)} $label';
    const steel = Color(0xFF7C828C);
    Widget plate(double weight) {
      final rank = barbell.plates.indexOf(weight);
      return Container(
        width: 20,
        height: 64 - rank * 7,
        margin: const EdgeInsets.symmetric(horizontal: 1),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _colors[rank],
          borderRadius: BorderRadius.circular(6),
        ),
        child: RotatedBox(
          quarterTurns: 3,
          child: Text(
            formatNumber(weight),
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color:
                  ThemeData.estimateBrightnessForColor(_colors[rank]) ==
                      Brightness.dark
                  ? Colors.white
                  : Colors.black,
            ),
          ),
        ),
      );
    }

    Widget rod(double width, double height) =>
        Container(width: width, height: height, color: steel);
    return Column(
      children: [
        ExcludeSemantics(
          child: SizedBox(
            height: 64,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                children: [
                  rod(22, 9),
                  for (final weight in side.reversed) plate(weight),
                  rod(7, 24),
                  rod(150, 6),
                  rod(7, 24),
                  for (final weight in side) plate(weight),
                  rod(22, 9),
                ],
              ),
            ),
          ),
        ),
        Text(
          side.isEmpty
              ? l10n.liveBar(bar)
              : l10n.livePlates(
                  bar,
                  '${side.map(formatNumber).join(' + ')} $label',
                ),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  final double share;

  const _RingPainter(this.share);

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(9);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 11;
    canvas.drawArc(
      bounds,
      0,
      2 * math.pi,
      false,
      paint..color = const Color(0x29FFFFFF),
    );
    if (share <= 0) return;
    final sweep = 2 * math.pi * share.clamp(0.0, 1.0);
    canvas
      ..drawArc(
        bounds,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 11
          ..color = PhysiqueOSColors.training.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawArc(
        bounds,
        -math.pi / 2,
        sweep,
        false,
        paint..color = PhysiqueOSColors.training,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => share != old.share;
}

/// How long ago [since] was, as a running clock: "24:10".
class RunningClock extends StatefulWidget {
  final DateTime since;

  const RunningClock({super.key, required this.since});

  @override
  State<RunningClock> createState() => _RunningClockState();
}

class _RunningClockState extends State<RunningClock> {
  late final _timer = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = math.max(
      0,
      DateTime.now().difference(widget.since).inSeconds,
    );
    String two(int number) => '$number'.padLeft(2, '0');
    final minutes = seconds ~/ 60 % 60;
    return Text(
      seconds < 3600
          ? '$minutes:${two(seconds % 60)}'
          : '${seconds ~/ 3600}:${two(minutes)}:${two(seconds % 60)}',
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    );
  }
}
