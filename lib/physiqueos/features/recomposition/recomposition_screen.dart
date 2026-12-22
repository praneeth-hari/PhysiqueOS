// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/user_entity.dart';
import 'package:opennutritracker/core/domain/entity/user_weight_goal_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/safe_url_launcher.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/load_or_retry.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/features/recomposition/recomposition.dart';
import 'package:opennutritracker/physiqueos/features/targets/domain/target_calculator.dart';
import 'package:opennutritracker/physiqueos/features/targets/presentation/apply_targets_today.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

typedef _Loaded = ({UserEntity? user, BaseTargets? day, bool ownTargets});

/// What body recomposition is, what the app sets for it, and the button that
/// chooses it.
class RecompositionScreen extends StatefulWidget {
  /// In onboarding nothing is stored yet: the button only answers `true`.
  final bool inOnboarding;
  final UserEntity? onboardingUser;

  const RecompositionScreen({super.key})
    : inOnboarding = false,
      onboardingUser = null;

  const RecompositionScreen.inOnboarding(this.onboardingUser, {super.key})
    : inOnboarding = true;

  static Future<void> open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const RecompositionScreen()));

  /// Whether the user chose it there.
  static Future<bool> explain(BuildContext context, UserEntity? user) async =>
      await Navigator.of(context).push(
        MaterialPageRoute<bool>(
          builder: (_) => RecompositionScreen.inOnboarding(user),
        ),
      ) ??
      false;

  @override
  State<RecompositionScreen> createState() => _RecompositionScreenState();
}

class _RecompositionScreenState extends State<RecompositionScreen> {
  /// The studies behind the page, named as they are cited.
  static const _sources = {
    'Barakat et al. 2020': 'https://doi.org/10.1519/SSC.0000000000000584',
    'Murphy & Koehler 2021': 'https://pubmed.ncbi.nlm.nih.gov/34623696/',
    'Morton et al. 2018': 'https://pubmed.ncbi.nlm.nih.gov/28698222/',
    'Jäger et al. 2017 (ISSN)': 'https://doi.org/10.1186/s12970-017-0177-8',
  };

  final _stamp = ProfileStamp.now();
  bool _saving = false;

  Future<_Loaded> _load() async {
    if (widget.inOnboarding) {
      final user = widget.onboardingUser;
      return (
        user: user,
        day: user == null ? null : Recomposition.previewFor(user),
        ownTargets: false,
      );
    }
    final user = await locator<GetUserUsecase>().getUserData();
    final config = await locator<GetConfigUsecase>().getConfig();
    return (
      user: user,
      day: Recomposition.previewFor(
        user,
        adjustment: config.userKcalAdjustment ?? 0,
      ),
      ownTargets: await locator<Recomposition>().hasOwnTargets(),
    );
  }

  Future<void> _choose() async {
    if (widget.inOnboarding) return Navigator.pop(context, true);
    setState(() => _saving = true);
    final saved = await saveOrTell(context, () async {
      final user = await locator<GetUserUsecase>().getUserData();
      final chosen = await locator<Recomposition>().choose(
        user,
        startedOn: _stamp,
      );
      if (!chosen) return;
      // A weekly rate would move the calories away from maintenance.
      user
        ..goal = UserWeightGoalEntity.maintainWeight
        ..weeklyWeightGoalKg = null;
      await locator<ProfileBloc>().updateUser(user);
      await applyTargetsToToday();
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) Navigator.pop(context);
  }

  Future<void> _openSource(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = S.of(context).errorOpeningBrowser;
    if (await tryLaunchExternalUrl(url)) return;
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recompositionName)),
      body: SafeArea(
        child: LoadOrRetry<_Loaded>(
          load: _load,
          builder: (context, loaded, _) => Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Dimens.spacing16),
                  child: _content(context, l10n, loaded),
                ),
              ),
              if (!_isGoalNow(loaded.user))
                Padding(
                  padding: const EdgeInsets.all(Dimens.spacing16),
                  child: Semantics(
                    identifier: 'recomposition-choose',
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _choose,
                        child: Text(l10n.recompositionChoose),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isGoalNow(UserEntity? user) =>
      !widget.inOnboarding &&
      user?.goal == UserWeightGoalEntity.maintainWeight &&
      locator<Recomposition>().isChosen.value;

  Widget _content(
    BuildContext context,
    PhysiqueStrings l10n,
    _Loaded loaded,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: Dimens.spacing16,
    children: [
      Text(l10n.recompositionIntro),
      if (loaded.day case final day?)
        AppCard(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: Dimens.spacing8,
            children: [
              _title(context, l10n.recompositionYourDay),
              if (loaded.ownTargets) ...[
                Text(l10n.recompositionOwnTargets),
                Text(
                  l10n.recompositionProteinIdea(day.protein.round().toString()),
                ),
              ] else ...[
                Text(
                  l10n.recompositionCalories(
                    EnergyDisplay.formatWithUnit(context, day.kcal),
                  ),
                ),
                Text(
                  l10n.recompositionProtein(
                    (day.protein / loaded.user!.weightKG).toStringAsFixed(1),
                    day.protein.round().toString(),
                  ),
                ),
                Text(
                  l10n.recompositionRest(
                    day.fat.round().toString(),
                    day.carbs.round().toString(),
                  ),
                ),
                Text(
                  l10n.recompositionChange,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
      _section(context, l10n.recompositionHow, [
        l10n.recompositionHowTrain,
        l10n.recompositionHowEat,
        l10n.recompositionHowProtein,
        l10n.recompositionHowMeasure,
      ]),
      _section(context, l10n.recompositionWho, [
        l10n.recompositionWhoGood,
        l10n.recompositionWhoHard,
      ]),
      _section(context, l10n.recompositionCareful, [
        l10n.recompositionCarefulText,
      ]),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, S.of(context).settingsSourcesLabel),
          for (final (index, MapEntry(:key, :value))
              in _sources.entries.indexed)
            Semantics(
              identifier: 'recomposition-source-${index + 1}',
              link: true,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => _openSource(value),
                child: Text(key),
              ),
            ),
        ],
      ),
    ],
  );

  static Widget _title(BuildContext context, String text) =>
      Text(text, style: Theme.of(context).textTheme.titleMedium);

  static Widget _section(
    BuildContext context,
    String title,
    List<String> lines,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Dimens.spacing8,
    children: [
      _title(context, title),
      for (final line in lines)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Dimens.spacing8,
          children: [
            const Text('•'),
            Expanded(child: Text(line)),
          ],
        ),
    ],
  );
}
