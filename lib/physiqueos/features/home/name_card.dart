// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/save_or_tell.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// On Today: asks for the name the app greets with, which onboarding does not.
/// Takes no space once the profile has one, or the user wants none.
class NameCard extends StatefulWidget {
  const NameCard({super.key});

  @override
  State<NameCard> createState() => _NameCardState();
}

class _NameCardState extends State<NameCard>
    with AutomaticKeepAliveClientMixin {
  static final _log = Logger('NameCard');
  static const _id = 'asked';

  final _name = TextEditingController();
  late final _skipped = JsonRecords<bool>(
    locator<PhysiqueStore>(),
    prefix: 'greetingName',
    fromJson: (_, json) => json['skipped'] == true,
    toJson: (skipped) => {'skipped': skipped},
  );

  /// The profile without a name, or null when there is nothing to ask.
  ProfileEntity? _profile;
  int _reads = 0;
  bool _busy = false;

  // Scrolling away must not lose what was typed.
  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  @override
  void didUpdateWidget(NameCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _read();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final read = ++_reads;
    var profile = locator<GetProfilesUsecase>().getActiveProfile();
    try {
      if (profile != null &&
          (profile.name.trim().isNotEmpty || await _skipped.get(_id) == true)) {
        profile = null;
      }
    } on Object catch (e, stack) {
      _log.warning('Could not read whether to ask for a name', e, stack);
      profile = null;
    }
    if (!mounted || read != _reads) return;
    if (profile?.id != _profile?.id) _name.clear();
    setState(() => _profile = profile);
  }

  Future<void> _finish(Future<void> Function() save, {String? name}) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = physiqueStringsOf(context);
    setState(() => _busy = true);
    final saved = await saveOrTell(context, save);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!saved) return;
    FocusScope.of(context).unfocus();
    if (name != null) {
      messenger?.showSnackBar(SnackBar(content: Text(l10n.nameHi(name))));
    }
    await _read();
  }

  void _save() {
    final profile = _profile;
    final name = _name.text.trim();
    if (profile == null || name.isEmpty || _busy) return;
    unawaited(
      _finish(() async {
        await locator<UpdateProfileUsecase>().updateProfile(
          ProfileEntity(
            id: profile.id,
            name: name,
            createdAt: profile.createdAt,
            boxSuffix: profile.boxSuffix,
            imagePath: profile.imagePath,
          ),
        );
        // The profile tab shows the name too.
        if (locator.isRegistered<ProfileBloc>()) {
          locator<ProfileBloc>().add(LoadProfileEvent());
        }
      }, name: name),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_profile == null) return const SizedBox.shrink();
    final l10n = physiqueStringsOf(context);
    final texts = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Dimens.spacing16,
        vertical: Dimens.spacing8,
      ),
      child: AppCard(
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.nameAsk, style: texts.titleMedium),
              const SizedBox(height: Dimens.spacing4),
              Text(l10n.nameAskHelp, style: texts.bodySmall),
              const SizedBox(height: Dimens.spacing12),
              Semantics(
                identifier: 'home-name-field',
                child: TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [LengthLimitingTextInputFormatter(40)],
                  onSubmitted: (_) => _save(),
                  decoration: InputDecoration(
                    labelText: S.of(context).profileNameLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(height: Dimens.spacing12),
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: Dimens.spacing8,
                children: [
                  Semantics(
                    identifier: 'home-name-skip',
                    child: TextButton(
                      onPressed: _busy
                          ? null
                          : () =>
                                _finish(() => _skipped.put(_id, true).orThrow),
                      child: Text(l10n.nameNotNow),
                    ),
                  ),
                  Semantics(
                    identifier: 'home-name-save',
                    child: ValueListenableBuilder(
                      valueListenable: _name,
                      builder: (context, typed, _) => FilledButton(
                        onPressed: _busy || typed.text.trim().isEmpty
                            ? null
                            : _save,
                        child: Text(S.of(context).buttonSaveLabel),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
