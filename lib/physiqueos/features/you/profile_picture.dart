// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_profiles_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/update_profile_usecase.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/physiqueos/core/presentation/dialogs.dart';
import 'package:opennutritracker/physiqueos/core/utils/profile_picture_files.dart';
import 'package:opennutritracker/physiqueos/core/utils/temporary_pictures.dart';
import 'package:opennutritracker/physiqueos/features/photos/presentation/photos_screen.dart';
import 'package:opennutritracker/physiqueos/features/you/adjust_picture_screen.dart';
import 'package:opennutritracker/physiqueos/features/you/profile_picture_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// The profile's round picture. A tap shows it large, where it can be moved and
/// zoomed, changed and removed. It is upstream's, which has it on the page of
/// the profile's name only.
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

  @override
  void didUpdateWidget(ProfilePicture oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Added or removed on upstream's page, which leaves ours behind.
    if (!_busy && oldWidget.profile != widget.profile) unawaited(_tidy());
  }

  Future<void> _tidy() async {
    try {
      // As it is kept now: what the page shows can be older than that.
      final profile = locator<GetProfilesUsecase>().getActiveProfile();
      if (profile == null) return;
      await ProfilePictureFiles.deleteOthers(
        profile.id,
        path: profile.imagePath,
      );
    } on Object catch (e) {
      _log.warning('Could not delete an old picture: ${e.runtimeType}');
    }
  }

  /// Shows the picture there is, or asks for one.
  Future<void> _open() async {
    if (_busy) return;
    final path = widget.profile.imagePath;
    if (path == null) return _choose();
    final action = await ProfilePictureScreen.open(context, widget.profile);
    if (!mounted) return;
    switch (action) {
      case PictureAction.adjust:
        await _work(() => _adjust(path));
      case PictureAction.change:
        await _choose();
      case PictureAction.remove:
        final question = physiqueStringsOf(context).pictureRemoveAsk;
        if (await confirmDelete(context, question)) {
          await _work(() => _keep(null));
        }
      case null:
        break;
    }
  }

  Future<void> _choose() async {
    final source = await askPhotoSource(context);
    if (source == null || !mounted) return;
    await _work(() async {
      final pick =
          widget.pick ?? (source) => ImagePicker().pickImage(source: source);
      final picked = await pick(source);
      if (picked == null) return;
      try {
        await _cutAndKeep(
          picked.path,
          keepWhole: (name) => UserImageStorage.importFrom(
            kind: UserImageKind.profile,
            ownerId: name,
            sourcePath: picked.path,
          ),
        );
      } finally {
        await deletePickedCopy(picked.path);
      }
    });
  }

  /// Cuts the picture at [path] anew, from the whole photo.
  Future<void> _adjust(String path) async {
    final whole = await ProfilePictureFiles.toAdjust(path);
    await _cutAndKeep(
      whole.path,
      // It is as the app keeps it already.
      keepWhole: (name) async => whole.copy(
        await UserImageStorage.absolutePath(
          UserImageStorage.relativePathFor(UserImageKind.profile, name),
        ),
      ),
    );
  }

  /// Has the user cut the photo at [path], and keeps the part and the whole.
  Future<void> _cutAndKeep(
    String path, {
    required Future<Object?> Function(String name) keepWhole,
  }) async {
    if (!mounted) return;
    final part = await AdjustPictureScreen.open(context, path);
    if (part == null) return;
    final names = ProfilePictureFiles.newNames(widget.profile.id);
    final temporary = File(
      '${(await getTemporaryDirectory()).path}/${names.shown}.png',
    );
    try {
      await temporary.writeAsBytes(part, flush: true);
      final shown = await UserImageStorage.importFrom(
        kind: UserImageKind.profile,
        ownerId: names.shown,
        sourcePath: temporary.path,
      );
      await keepWhole(names.whole);
      await _keep(shown);
    } finally {
      await deletePickedCopy(temporary.path);
    }
  }

  Future<void> _work(Future<void> Function() work) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = physiqueStringsOf(context).photosPickFailed;
    setState(() => _busy = true);
    try {
      await work();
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
    await ProfilePictureFiles.deleteOthers(profile.id, path: path);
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
          : physiqueStringsOf(context).pictureOpen,
      excludeSemantics: true,
      onTap: _open,
      child: InkResponse(
        onTap: _open,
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
