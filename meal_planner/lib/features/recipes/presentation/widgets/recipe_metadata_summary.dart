import 'package:flutter/material.dart';

/// Compact icon + label item used in recipe detail metadata blocks.
class RecipeInfoItem extends StatelessWidget {
  const RecipeInfoItem({required this.icon, required this.label, super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [Icon(icon, size: 18), const SizedBox(width: 4), Text(label)],
    );
  }
}

/// Recipe metadata block displaying servings, public badge, prep/cook times,
/// and optional origin.
///
/// Aligns servings, the public chip, and prep time on the same vertical center
/// line, placing cook time directly underneath prep time.
class RecipeMetadataSummary extends StatelessWidget {
  const RecipeMetadataSummary({
    required this.servingsLabel,
    this.publicBadgeLabel,
    this.prepTimeLabel,
    this.cookTimeLabel,
    this.originLabel,
    super.key,
  });

  final String servingsLabel;
  final String? publicBadgeLabel;
  final String? prepTimeLabel;
  final String? cookTimeLabel;
  final String? originLabel;

  @override
  Widget build(BuildContext context) {
    final servingsWidget = RecipeInfoItem(
      key: const ValueKey('recipe-meta-servings'),
      icon: Icons.people_outline,
      label: servingsLabel,
    );
    final publicChip = publicBadgeLabel == null
        ? null
        : _PublicRecipeBadge(label: publicBadgeLabel!);
    final prepWidget = prepTimeLabel == null
        ? null
        : RecipeInfoItem(
            key: const ValueKey('recipe-meta-prep-time'),
            icon: Icons.timer_outlined,
            label: prepTimeLabel!,
          );
    final cookWidget = cookTimeLabel == null
        ? null
        : RecipeInfoItem(
            key: const ValueKey('recipe-meta-cook-time'),
            icon: Icons.local_fire_department_outlined,
            label: cookTimeLabel!,
          );

    final topTimeWidget = prepWidget ?? cookWidget;
    final bottomTimeWidget = prepWidget != null ? cookWidget : null;
    final largeTextScale = MediaQuery.textScalerOf(context).scale(14) > 18;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (largeTextScale || constraints.maxWidth < 360) {
              return Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  servingsWidget,
                  ?publicChip,
                  if (topTimeWidget != null)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        topTimeWidget,
                        if (bottomTimeWidget != null) ...[
                          const SizedBox(height: 6),
                          bottomTimeWidget,
                        ],
                      ],
                    ),
                ],
              );
            }

            return Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    servingsWidget,
                    if (publicChip != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: publicChip,
                      ),
                    if (topTimeWidget != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: topTimeWidget,
                      ),
                  ],
                ),
                if (bottomTimeWidget != null)
                  TableRow(
                    children: [
                      const SizedBox.shrink(),
                      if (publicChip != null) const SizedBox.shrink(),
                      Padding(
                        padding: const EdgeInsets.only(left: 16, top: 6),
                        child: bottomTimeWidget,
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
        if (originLabel != null) ...[
          const SizedBox(height: 8),
          RecipeInfoItem(
            key: const ValueKey('recipe-meta-origin'),
            icon: Icons.place_outlined,
            label: originLabel!,
          ),
        ],
      ],
    );
  }
}

class _PublicRecipeBadge extends StatelessWidget {
  const _PublicRecipeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textStyle = Theme.of(
      context,
    ).textTheme.labelLarge?.copyWith(color: colorScheme.onSecondaryContainer);
    return DecoratedBox(
      key: const ValueKey('recipe-meta-public-chip'),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.public, size: 16, color: colorScheme.primary),
            const SizedBox(width: 6),
            Text(label, style: textStyle),
          ],
        ),
      ),
    );
  }
}
