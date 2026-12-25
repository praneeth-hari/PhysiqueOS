// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

/// Rows in one card with lines between them, like the lists of an iPhone.
class InsetGroup extends StatelessWidget {
  final String? title;
  final List<Widget> children;

  const InsetGroup({super.key, this.title, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Dimens.spacing16,
      Dimens.spacing16,
      Dimens.spacing16,
      0,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title case final title?)
          Padding(
            padding: const EdgeInsets.only(
              left: Dimens.spacing4,
              bottom: Dimens.spacing8,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(height: 1, indent: 60),
                child,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

/// A row of an [InsetGroup], with its icon on a colored square.
class InsetTile extends StatelessWidget {
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

  /// What is set now, before the arrow. Below the title with large text.
  final String? value;

  /// An arrow by default.
  final Widget? trailing;
  final VoidCallback? onTap;

  const InsetTile({
    super.key,
    required this.id,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isLarge = MediaQuery.textScalerOf(context).scale(10) > 14;
    final below = subtitle ?? (isLarge ? value : null);
    const arrow = Icon(Icons.chevron_right_rounded);
    return Semantics(
      identifier: id,
      child: ListTile(
        minLeadingWidth: 32,
        horizontalTitleGap: Dimens.spacing12,
        leading: _ColoredIcon(icon, color),
        title: Text(title),
        subtitle: below == null
            ? null
            : Text(below, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing:
            trailing ??
            (value == null || isLarge
                ? arrow
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: Dimens.spacing4,
                    children: [
                      Text(
                        value!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      arrow,
                    ],
                  )),
        onTap: onTap,
      ),
    );
  }
}

/// A switch in an [InsetGroup].
class InsetSwitch extends StatelessWidget {
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const InsetSwitch({
    super.key,
    required this.id,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    child: ListTileTheme.merge(
      minLeadingWidth: 32,
      horizontalTitleGap: Dimens.spacing12,
      child: SwitchListTile(
        secondary: _ColoredIcon(icon, color),
        title: Text(title),
        value: value,
        onChanged: onChanged,
      ),
    ),
  );
}

class _ColoredIcon extends StatelessWidget {
  final IconData icon;
  final Color color;

  const _ColoredIcon(this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(9),
    ),
    child: Icon(
      icon,
      size: 19,
      color: ThemeData.estimateBrightnessForColor(color) == Brightness.dark
          ? Colors.white
          : Colors.black,
    ),
  );
}
