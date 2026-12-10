import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/features/regions/domain/spain_map_shapes.dart';
import 'package:meal_planner/features/regions/domain/spain_province_map_shapes.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';

/// Communities too small to tap on the map; drawn as markers instead.
const _markerCommunities = {'CE', 'ML'};
const _markerRadius = 9.0;
const _markerHitRadius = 24.0;
const _provinceAnchorHitRadius = 36.0;

final Map<String, List<Path>> _communityPaths = {
  for (final entry in spainCommunityShapes.entries)
    entry.key: _ringsToPaths(entry.value),
};

final Map<String, Map<String, List<Path>>> _provincePathsCache = {};

List<Path> _ringsToPaths(List<List<double>> rings) => [
  for (final ring in rings)
    Path()..addPolygon([
      for (var i = 0; i + 1 < ring.length; i += 2) Offset(ring[i], ring[i + 1]),
    ], true),
];

Map<String, List<Path>> _provincePathsFor(String communityCode) {
  return _provincePathsCache.putIfAbsent(communityCode, () {
    final data = spainCommunityProvinceMaps[communityCode];
    if (data == null) return const {};
    return {
      for (final entry in data.shapes.entries)
        entry.key: _ringsToPaths(entry.value),
    };
  });
}

Offset _anchorOf(String code) {
  final anchor = spainCommunityAnchors[code]!;
  return Offset(anchor[0], anchor[1]);
}

/// Returns the community code under [point] (in map units), if any.
String? spainCommunityAt(Offset point) {
  for (final entry in _communityPaths.entries) {
    if (entry.value.any((path) => path.contains(point))) return entry.key;
  }
  for (final code in _markerCommunities) {
    if ((_anchorOf(code) - point).distance <= _markerHitRadius) return code;
  }
  return null;
}

/// Returns the province code under [point] (in that community's map units).
String? spainProvinceAt(String communityCode, Offset point) {
  final data = spainCommunityProvinceMaps[communityCode];
  if (data == null) return null;
  final paths = _provincePathsFor(communityCode);
  for (final entry in paths.entries) {
    if (entry.value.any((path) => path.contains(point))) return entry.key;
  }
  // Fallback near province label/badge anchor (helpful around islands/bays).
  String? nearest;
  var bestDistance = _provinceAnchorHitRadius;
  for (final entry in data.anchors.entries) {
    final anchor = Offset(entry.value[0], entry.value[1]);
    final distance = (anchor - point).distance;
    if (distance <= bestDistance) {
      bestDistance = distance;
      nearest = entry.key;
    }
  }
  return nearest;
}

/// Interactive map of Spain's autonomous communities.
///
/// When [counts] is given, communities are shaded by how many recipes they
/// have and a badge shows the number.
class SpainRegionMap extends StatelessWidget {
  const SpainRegionMap({
    super.key,
    this.selectedCommunity,
    this.selectedCommunities = const {},
    this.counts,
    this.onCommunityTap,
    this.maxHeight,
  });

  final String? selectedCommunity;
  final Set<String> selectedCommunities;
  final Map<String, int>? counts;
  final ValueChanged<String>? onCommunityTap;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget map = AspectRatio(
      aspectRatio: spainMapWidth / spainMapHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scale = constraints.maxWidth / spainMapWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onCommunityTap == null
                ? null
                : (details) {
                    final code = spainCommunityAt(
                      details.localPosition / scale,
                    );
                    if (code != null) onCommunityTap!(code);
                  },
            child: CustomPaint(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              painter: _SpainMapPainter(
                colorScheme: theme.colorScheme,
                labelStyle: theme.textTheme.labelSmall!,
                selectedCommunities: {
                  ...selectedCommunities,
                  ?selectedCommunity,
                },
                counts: counts,
              ),
            ),
          );
        },
      ),
    );
    if (maxHeight != null) {
      map = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight!),
          child: map,
        ),
      );
    }
    return Semantics(label: context.l10n.spainMapSemantics, child: map);
  }
}

/// Interactive map of a single multi-province community, divided into its
/// provinces. Keeps the same aspect ratio as [SpainRegionMap] so drilling
/// down does not shift the surrounding layout.
class SpainCommunityProvinceMap extends StatelessWidget {
  const SpainCommunityProvinceMap({
    super.key,
    required this.communityCode,
    this.selectedProvince,
    this.selectedProvinces = const {},
    this.counts,
    this.onProvinceTap,
    this.maxHeight,
  });

  final String communityCode;
  final String? selectedProvince;
  final Set<String> selectedProvinces;
  final Map<String, int>? counts;
  final ValueChanged<String>? onProvinceTap;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final community = spainCommunityByCode(communityCode);
    final data = spainCommunityProvinceMaps[communityCode];
    if (community == null || data == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final names = {
      for (final p in community.provinces) p.code: _shortProvinceName(p),
    };

    Widget map = AspectRatio(
      aspectRatio: spainMapWidth / spainMapHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final transform = _fitContain(size, data.width, data.height);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: onProvinceTap == null
                ? null
                : (details) {
                    final local = details.localPosition;
                    final mapPoint = Offset(
                      (local.dx - transform.dx) / transform.scale,
                      (local.dy - transform.dy) / transform.scale,
                    );
                    final code = spainProvinceAt(communityCode, mapPoint);
                    if (code != null) onProvinceTap!(code);
                  },
            child: CustomPaint(
              size: size,
              painter: _CommunityProvinceMapPainter(
                communityCode: communityCode,
                data: data,
                provinceNames: names,
                colorScheme: theme.colorScheme,
                labelStyle: theme.textTheme.labelSmall!,
                selectedProvinces: {...selectedProvinces, ?selectedProvince},
                counts: counts,
              ),
            ),
          );
        },
      ),
    );
    if (maxHeight != null) {
      map = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight!),
          child: map,
        ),
      );
    }

    return Semantics(
      label: context.l10n.spainProvinceMapSemantics(community.name),
      child: map,
    );
  }
}

String _shortProvinceName(SpainProvince province) {
  if (province.code == 'TF') return 'S. C. Tenerife';
  return province.name;
}

({double scale, double dx, double dy}) _fitContain(
  Size box,
  double contentWidth,
  double contentHeight,
) {
  final scale = math.min(box.width / contentWidth, box.height / contentHeight);
  final dx = (box.width - contentWidth * scale) / 2;
  final dy = (box.height - contentHeight * scale) / 2;
  return (scale: scale, dx: dx, dy: dy);
}

Color _regionFill({
  required ColorScheme colorScheme,
  required bool selected,
  required int count,
  required int maxCount,
}) {
  if (selected) return colorScheme.primary;
  final base = colorScheme.surfaceContainerHighest;
  if (count == 0 || maxCount == 0) return base;
  final intensity = 0.25 + 0.55 * (count / maxCount);
  return Color.lerp(base, colorScheme.primary, intensity)!;
}

void _paintCountPill({
  required Canvas canvas,
  required Offset center,
  required int count,
  required TextStyle labelStyle,
  required ColorScheme colorScheme,
  required bool highlighted,
}) {
  final bg = highlighted
      ? colorScheme.secondaryContainer
      : colorScheme.surface.withValues(alpha: 0.9);
  final fg = highlighted
      ? colorScheme.onSecondaryContainer
      : colorScheme.onSurfaceVariant;

  final painter = TextPainter(
    text: TextSpan(
      text: count > 999 ? '999+' : '$count',
      style: labelStyle.copyWith(
        color: fg,
        fontWeight: highlighted ? FontWeight.w700 : FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();

  final width = math.max(painter.width + 10, painter.height + 4);
  final rect = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: width, height: painter.height + 4),
    Radius.circular(painter.height),
  );
  canvas.drawRRect(rect, Paint()..color = bg);
  canvas.drawRRect(
    rect,
    Paint()
      ..style = PaintingStyle.stroke
      ..color = fg.withValues(alpha: 0.3),
  );
  painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
}

class _SpainMapPainter extends CustomPainter {
  _SpainMapPainter({
    required this.colorScheme,
    required this.labelStyle,
    required this.selectedCommunities,
    required this.counts,
  });

  final ColorScheme colorScheme;
  final TextStyle labelStyle;
  final Set<String> selectedCommunities;
  final Map<String, int>? counts;

  int get _maxCount =>
      counts == null || counts!.isEmpty ? 0 : counts!.values.reduce(math.max);

  Color _fillFor(String code) => _regionFill(
    colorScheme: colorScheme,
    selected: selectedCommunities.contains(code),
    count: counts?[code] ?? 0,
    maxCount: _maxCount,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / spainMapWidth;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = colorScheme.surface
      ..strokeWidth = 1.2 / scale
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.scale(scale);

    const inset = spainCanariasInset;
    canvas.drawRRect(
      RRect.fromLTRBR(
        inset[0] + 2,
        inset[1] + 2,
        inset[2] - 2,
        inset[3] - 2,
        const Radius.circular(8),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = colorScheme.outlineVariant
        ..strokeWidth = 1 / scale,
    );

    for (final entry in _communityPaths.entries) {
      final fill = Paint()..color = _fillFor(entry.key);
      for (final path in entry.value) {
        canvas.drawPath(path, fill);
        canvas.drawPath(path, border);
      }
    }

    for (final code in _markerCommunities) {
      final center = _anchorOf(code);
      canvas.drawCircle(center, _markerRadius, Paint()..color = _fillFor(code));
      canvas.drawCircle(
        center,
        _markerRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = colorScheme.outline
          ..strokeWidth = 1 / scale,
      );
    }
    canvas.restore();

    final counts = this.counts;
    if (counts == null) return;
    for (final entry in counts.entries) {
      if (entry.value <= 0 || !spainCommunityAnchors.containsKey(entry.key)) {
        continue;
      }
      _paintCountPill(
        canvas: canvas,
        center: _anchorOf(entry.key) * scale,
        count: entry.value,
        labelStyle: labelStyle,
        colorScheme: colorScheme,
        highlighted: true,
      );
    }
  }

  @override
  bool shouldRepaint(_SpainMapPainter oldDelegate) =>
      oldDelegate.colorScheme != colorScheme ||
      oldDelegate.labelStyle != labelStyle ||
      !setEquals(oldDelegate.selectedCommunities, selectedCommunities) ||
      oldDelegate.counts != counts;
}

class _CommunityProvinceMapPainter extends CustomPainter {
  _CommunityProvinceMapPainter({
    required this.communityCode,
    required this.data,
    required this.provinceNames,
    required this.colorScheme,
    required this.labelStyle,
    required this.selectedProvinces,
    required this.counts,
  });

  final String communityCode;
  final CommunityProvinceMapData data;
  final Map<String, String> provinceNames;
  final ColorScheme colorScheme;
  final TextStyle labelStyle;
  final Set<String> selectedProvinces;
  final Map<String, int>? counts;

  int get _maxCount =>
      counts == null || counts!.isEmpty ? 0 : counts!.values.reduce(math.max);

  @override
  void paint(Canvas canvas, Size size) {
    final t = _fitContain(size, data.width, data.height);
    final paths = _provincePathsFor(communityCode);
    final maxCount = _maxCount;

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = colorScheme.surface
      ..strokeWidth = 1.6 / t.scale
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(t.dx, t.dy);
    canvas.scale(t.scale);

    for (final entry in paths.entries) {
      final fill = Paint()
        ..color = _regionFill(
          colorScheme: colorScheme,
          selected: selectedProvinces.contains(entry.key),
          count: counts?[entry.key] ?? 0,
          maxCount: maxCount,
        );
      for (final path in entry.value) {
        canvas.drawPath(path, fill);
        canvas.drawPath(path, border);
      }
    }
    canvas.restore();

    final nameStyle = labelStyle.copyWith(
      fontSize: 9.5,
      fontWeight: FontWeight.w600,
    );

    for (final entry in data.anchors.entries) {
      final code = entry.key;
      final center = Offset(
        t.dx + entry.value[0] * t.scale,
        t.dy + entry.value[1] * t.scale,
      );
      final name = provinceNames[code] ?? code;
      final count = counts?[code];
      final selected = selectedProvinces.contains(code);

      if (count != null) {
        // Show province name neatly above its count pill.
        _paintNameTag(
          canvas: canvas,
          center: center - const Offset(0, 10),
          label: name,
          style: nameStyle,
          selected: selected,
        );
        _paintCountPill(
          canvas: canvas,
          center: center + const Offset(0, 8),
          count: count,
          labelStyle: labelStyle.copyWith(fontSize: 10),
          colorScheme: colorScheme,
          highlighted: count > 0 || selected,
        );
      } else {
        _paintNameTag(
          canvas: canvas,
          center: center,
          label: name,
          style: nameStyle,
          selected: selected,
        );
      }
    }
  }

  void _paintNameTag({
    required Canvas canvas,
    required Offset center,
    required String label,
    required TextStyle style,
    required bool selected,
  }) {
    final bg = selected
        ? colorScheme.primaryContainer.withValues(alpha: 0.94)
        : colorScheme.surface.withValues(alpha: 0.85);
    final fg = selected
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurface;
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: style.copyWith(color: fg),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: painter.width + 6,
        height: painter.height + 3,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = bg);
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_CommunityProvinceMapPainter oldDelegate) =>
      oldDelegate.communityCode != communityCode ||
      oldDelegate.colorScheme != colorScheme ||
      oldDelegate.labelStyle != labelStyle ||
      !setEquals(oldDelegate.selectedProvinces, selectedProvinces) ||
      oldDelegate.counts != counts;
}
