// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/profile_entity.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/user_image_storage.dart';
import 'package:opennutritracker/features/profile/presentation/utils/profile_display_name.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

enum PictureAction { adjust, change, remove }

/// The profile's picture on the whole page, and what can be done with it.
class ProfilePictureScreen extends StatelessWidget {
  final ProfileEntity profile;
  final File picture;

  const ProfilePictureScreen._({required this.profile, required this.picture});

  /// What the user wants to do with the picture of [profile], if anything.
  static Future<PictureAction?> open(
    BuildContext context,
    ProfileEntity profile,
  ) async {
    final navigator = Navigator.of(context);
    final picture = File(
      await UserImageStorage.absolutePath(profile.imagePath!),
    );
    if (!navigator.mounted) return null;
    return navigator.push(
      MaterialPageRoute<PictureAction>(
        builder: (_) =>
            ProfilePictureScreen._(profile: profile, picture: picture),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    final name = profileDisplayName(context, profile);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(backgroundColor: Colors.black, title: Text(name)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 5,
                child: SizedBox.expand(
                  child: Image.file(
                    picture,
                    fit: BoxFit.contain,
                    semanticLabel: name,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Action(
                    PictureAction.adjust,
                    icon: Icons.crop_rounded,
                    label: l10n.pictureAdjust,
                  ),
                  _Action(
                    PictureAction.change,
                    icon: Icons.photo_camera_rounded,
                    label: S.of(context).profileImageReplace,
                  ),
                  _Action(
                    PictureAction.remove,
                    icon: Icons.delete_outline_rounded,
                    label: S.of(context).profileImageRemove,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final PictureAction action;
  final IconData icon;
  final String label;

  const _Action(this.action, {required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      identifier: 'picture-${action.name}',
      container: true,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Dimens.spacing12),
        onTap: () => Navigator.pop(context, action),
        child: Padding(
          padding: const EdgeInsets.all(Dimens.spacing8),
          child: Column(
            children: [
              Icon(icon),
              const SizedBox(height: Dimens.spacing4),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
