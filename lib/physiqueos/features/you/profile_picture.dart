// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The profile's round picture, which is tapped to choose another one. It is
/// upstream's, which has it on the page of the profile's name only.
class ProfilePicture extends StatefulWidget {
  final ProfileEntity profile;
  final Future<void> Function() onChanged;
  final PickPhoto? pick;

  const ProfilePicture(
    this.profile, {
    super.key,
    required this.onChanged,
    this.pick,
  });

  @override
  State<ProfilePicture> createState() => _ProfilePictureState();
}

class _ProfilePictureState extends State<ProfilePicture> {
  static final _log = Logger('ProfilePicture');

  bool _busy = false;

  Future<void> _choose() async {
    if (_busy) return;
    final hasOne = widget.profile.imagePath != null;
    var removes = false;
    final source = await askPhotoSource(
      context,
      onRemove: hasOne ? () => removes = true : null,
    );
    if (!mounted || (source == null && !removes)) return;
    final messenger = ScaffoldMessenger.of(context);
    final failed = physiqueStringsOf(context).photosPickFailed;
    setState(() => _busy = true);
    try {
      if (source == null) {
        await _keep(null);
      } else {
        final pick =
            widget.pick ?? (source) => ImagePicker().pickImage(source: source);
        final picked = await pick(source);
        if (picked == null) return;
        // A name of its own, or the old picture would stay in memory.
        final path = await UserImageStorage.importFrom(
          kind: UserImageKind.profile,
          ownerId:
              '${widget.profile.id}-${DateTime.now().millisecondsSinceEpoch}',
          sourcePath: picked.path,
        );
        await _keep(path);
        await deletePickedCopy(picked.path);
      }
    } on Object catch (e) {
      // The error can have the picture's path in it.
      _log.warning('Could not keep the profile picture: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Makes the picture at [path] the profile's, and deletes the ones before.
  Future<void> _keep(String? path) async {
    final profile = widget.profile;
    await locator<UpdateProfileUsecase>().updateProfile(
      ProfileEntity(
        id: profile.id,
        name: profile.name,
        createdAt: profile.createdAt,
        boxSuffix: profile.boxSuffix,
        imagePath: path,
      ),
    );
    // Not only the last one: upstream's page leaves ours when it adds its own.
    final folder = await UserImageStorage.ensureDirectory(
      UserImageKind.profile,
    );
    for (final file in await folder.list().toList()) {
      final name = file.uri.pathSegments.last;
      if (name.startsWith(profile.id) && path?.split('/').last != name) {
        await file.delete();
      }
    }
    // Today shows it too.
    if (locator.isRegistered<HomeBloc>()) {
      locator<HomeBloc>().add(const LoadItemsEvent());
    }
    if (mounted) await widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = S.of(context);
    return Semantics(
      identifier: 'you-picture',
      container: true,
      button: true,
      label: widget.profile.imagePath == null
          ? s.profileImageLabel
          : s.profileImageReplace,
      excludeSemantics: true,
      onTap: _choose,
      child: InkResponse(
        onTap: _choose,
        child: SizedBox(
          width: 60,
          height: 56,
          child: Stack(
            children: [
              ProfileAvatar(profile: widget.profile, radius: 28),
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.cardTheme.color ?? theme.cardColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.photo_camera_rounded,
                    size: 12,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
