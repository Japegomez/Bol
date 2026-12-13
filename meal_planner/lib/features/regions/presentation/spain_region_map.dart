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
/// have and a badge shows the number. Supports pinch-to-zoom, panning while
/// zoomed, and zoom controls.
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
    return _ZoomableMapFrame(
      maxHeight: maxHeight,
      semanticsLabel: context.l10n.spainMapSemantics,
      childBuilder: (context, constraints) {
        final scale = constraints.maxWidth / spainMapWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onCommunityTap == null
              ? null
              : (details) {
                  final code = spainCommunityAt(details.localPosition / scale);
                  if (code != null) onCommunityTap!(code);
                },
          child: CustomPaint(
            size: Size(constraints.maxWidth, constraints.maxHeight),
            painter: _SpainMapPainter(
              colorScheme: theme.colorScheme,
              labelStyle: theme.textTheme.labelSmall!,
              selectedCommunities: {...selectedCommunities, ?selectedCommunity},
              counts: counts,
            ),
          ),
        );
      },
    );
  }
}

/// Interactive map of a single multi-province community, divided into its
/// provinces. Keeps the same aspect ratio as [SpainRegionMap] so drilling
/// down does not shift the surrounding layout. Supports pinch-to-zoom,
/// panning while zoomed, and zoom controls.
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

    return _ZoomableMapFrame(
      maxHeight: maxHeight,
      semanticsLabel: context.l10n.spainProvinceMapSemantics(community.name),
      resetKey: communityCode,
      childBuilder: (context, constraints) {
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
    );
  }
}

class _ZoomableMapFrame extends StatefulWidget {
  const _ZoomableMapFrame({
    required this.semanticsLabel,
    required this.childBuilder,
    this.maxHeight,
    this.resetKey,
  });

  final String semanticsLabel;
  final Widget Function(BuildContext context, BoxConstraints constraints)
  childBuilder;
  final double? maxHeight;
  final Object? resetKey;

  @override
  State<_ZoomableMapFrame> createState() => _ZoomableMapFrameState();
}

class _ZoomableMapFrameState extends State<_ZoomableMapFrame> {
  static const _minScale = 1.0;
  static const _maxScale = 5.0;
  static const _zoomStep = 1.5;

  final TransformationController _controller = TransformationController();
  Key _viewerKey = UniqueKey();
  Size? _lastViewportSize;
  double _scale = _minScale;

  bool get _isZoomed => _scale > _minScale + 0.01;
  bool get _canZoomIn => _scale < _maxScale - 0.01;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleTransformChange);
  }

  @override
  void didUpdateWidget(covariant _ZoomableMapFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) {
      _resetZoom();
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleTransformChange);
    _controller.dispose();
    super.dispose();
  }

  void _handleTransformChange() {
    final nextScale = _controller.value.getMaxScaleOnAxis();
    if ((nextScale - _scale).abs() > 0.01 && mounted) {
      setState(() => _scale = nextScale);
    }
  }

  void _resetZoom() {
    // Identity on the same controller (callers/tests may hold the reference),
    // then renew InteractiveViewer to drop any in-flight pinch inertia.
    _controller.value = Matrix4.identity();
    if (!mounted) return;
    setState(() {
      _viewerKey = UniqueKey();
      _scale = _minScale;
    });
  }

  void _clampTransformToViewport(Size viewportSize) {
    final scale = _controller.value.getMaxScaleOnAxis();
    if (scale <= _minScale + 0.001) {
      if (_controller.value != Matrix4.identity()) {
        _controller.value = Matrix4.identity();
      }
      return;
    }

    final translation = _controller.value.getTranslation();
    final minTx = viewportSize.width * (1 - scale);
    final minTy = viewportSize.height * (1 - scale);
    final tx = translation.x.clamp(minTx, 0.0);
    final ty = translation.y.clamp(minTy, 0.0);
    if ((tx - translation.x).abs() < 0.5 && (ty - translation.y).abs() < 0.5) {
      return;
    }
    _controller.value = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  void _zoomBy(double factor, Size viewportSize) {
    final currentScale = _controller.value.getMaxScaleOnAxis();
    final nextScale = (currentScale * factor).clamp(_minScale, _maxScale);
    if ((nextScale - currentScale).abs() < 0.001) return;
    if (nextScale <= _minScale + 0.001) {
      _resetZoom();
      return;
    }

    final focal = Offset(viewportSize.width / 2, viewportSize.height / 2);
    final sceneFocal = _controller.toScene(focal);
    final minTx = viewportSize.width * (1 - nextScale);
    final minTy = viewportSize.height * (1 - nextScale);
    final tx = (focal.dx - sceneFocal.dx * nextScale).clamp(minTx, 0.0);
    final ty = (focal.dy - sceneFocal.dy * nextScale).clamp(minTy, 0.0);

    _controller.value = Matrix4.identity()
      ..translateByDouble(tx, ty, 0, 1)
      ..scaleByDouble(nextScale, nextScale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;

    Widget map = AspectRatio(
      aspectRatio: spainMapWidth / spainMapHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportSize = Size(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          final previous = _lastViewportSize;
          if (previous != null && previous != viewportSize && _isZoomed) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _clampTransformToViewport(viewportSize);
            });
          }
          _lastViewportSize = viewportSize;
          return ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    key: _viewerKey,
                    transformationController: _controller,
                    minScale: _minScale,
                    maxScale: _maxScale,
                    boundaryMargin: EdgeInsets.zero,
                    clipBehavior: Clip.hardEdge,
                    // At 1×, leave one-finger drags to ancestor scrollables;
                    // pinch-to-zoom stays enabled via scaleEnabled.
                    panEnabled: _isZoomed,
                    scaleEnabled: true,
                    child: widget.childBuilder(context, constraints),
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Material(
                    color: colorScheme.surfaceContainerHigh.withValues(
                      alpha: 0.9,
                    ),
                    elevation: 1,
                    borderRadius: BorderRadius.circular(20),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MapZoomButton(
                          key: const ValueKey('map-zoom-in'),
                          icon: Icons.add,
                          tooltip: l10n.mapZoomInTooltip,
                          onPressed: _canZoomIn
                              ? () => _zoomBy(_zoomStep, viewportSize)
                              : null,
                        ),
                        _MapZoomButton(
                          key: const ValueKey('map-zoom-out'),
                          icon: Icons.remove,
                          tooltip: l10n.mapZoomOutTooltip,
                          onPressed: _isZoomed
                              ? () => _zoomBy(1 / _zoomStep, viewportSize)
                              : null,
                        ),
                        if (_isZoomed)
                          _MapZoomButton(
                            key: const ValueKey('map-zoom-reset'),
                            icon: Icons.fit_screen,
                            tooltip: l10n.mapZoomResetTooltip,
                            onPressed: _resetZoom,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (widget.maxHeight != null) {
      map = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: widget.maxHeight!),
          child: map,
        ),
      );
    }

    return Semantics(label: widget.semanticsLabel, child: map);
  }
}

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 18),
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
      padding: EdgeInsets.zero,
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
