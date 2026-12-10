import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';
import 'package:meal_planner/features/regions/presentation/spain_region_map.dart';

/// Result of [showRecipeOriginPicker]; `origin == null` means "remove origin".
typedef RecipeOriginPick = ({RecipeOrigin? origin});

/// Opens the full-screen origin picker. Returns `null` when dismissed.
Future<RecipeOriginPick?> showRecipeOriginPicker(
  BuildContext context, {
  RecipeOrigin? initial,
}) {
  return Navigator.of(context).push<RecipeOriginPick>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => RecipeOriginPickerScreen(initial: initial),
    ),
  );
}

class RecipeOriginPickerScreen extends StatefulWidget {
  const RecipeOriginPickerScreen({super.key, this.initial});

  final RecipeOrigin? initial;

  @override
  State<RecipeOriginPickerScreen> createState() =>
      _RecipeOriginPickerScreenState();
}

class _RecipeOriginPickerScreenState extends State<RecipeOriginPickerScreen> {
  late String? _communityCode = widget.initial?.communityCode;
  late String? _provinceCode = widget.initial?.provinceCode;
  late bool _viewingProvinces =
      widget.initial != null && !widget.initial!.community.isSingleProvince;
  late final TextEditingController _localityController = TextEditingController(
    text: widget.initial?.locality ?? '',
  );

  @override
  void dispose() {
    _localityController.dispose();
    super.dispose();
  }

  SpainCommunity? get _community => spainCommunityByCode(_communityCode);

  void _selectCommunity(String code) {
    final community = spainCommunityByCode(code)!;
    setState(() {
      if (code != _communityCode) {
        _communityCode = code;
        _provinceCode = community.isSingleProvince
            ? community.provinces.single.code
            : null;
      }
      _viewingProvinces = !community.isSingleProvince;
    });
  }

  void _toggleProvince(String provinceCode) {
    setState(() {
      _provinceCode = _provinceCode == provinceCode ? null : provinceCode;
    });
  }

  void _confirm() {
    final code = _communityCode;
    if (code == null) return;
    Navigator.pop<RecipeOriginPick>(context, (
      origin: RecipeOrigin.fromCodes(
        code,
        _provinceCode,
        locality: _localityController.text,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final community = _community;
    final showProvinceMap =
        _viewingProvinces && community != null && !community.isSingleProvince;
    final mapMaxHeight = (MediaQuery.sizeOf(context).height * 0.55).clamp(
      420.0,
      640.0,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recipeOriginPickerTitle),
        actions: [
          if (widget.initial != null)
            TextButton(
              onPressed: () =>
                  Navigator.pop<RecipeOriginPick>(context, (origin: null)),
              child: Text(l10n.recipeOriginClear),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (showProvinceMap)
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _viewingProvinces = false),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: Text(l10n.exploreRegionsBackToSpain),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    community.name,
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          else
            Text(
              l10n.recipeOriginPickerHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: showProvinceMap
                ? SpainCommunityProvinceMap(
                    key: ValueKey('picker-prov-${community.code}'),
                    communityCode: community.code,
                    selectedProvince: _provinceCode,
                    maxHeight: mapMaxHeight,
                    onProvinceTap: _toggleProvince,
                  )
                : SpainRegionMap(
                    key: const ValueKey('picker-spain'),
                    selectedCommunity: _communityCode,
                    maxHeight: mapMaxHeight,
                    onCommunityTap: _selectCommunity,
                  ),
          ),
          const SizedBox(height: 16),
          if (community != null) ...[
            Text(community.name, style: theme.textTheme.titleLarge),
            if (!community.isSingleProvince) ...[
              const SizedBox(height: 12),
              Text(
                l10n.recipeOriginProvinceLabel,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.recipeOriginWholeCommunity),
                    selected: _provinceCode == null,
                    onSelected: (_) => setState(() => _provinceCode = null),
                  ),
                  for (final province in community.provinces)
                    ChoiceChip(
                      label: Text(province.name),
                      selected: _provinceCode == province.code,
                      onSelected: (_) =>
                          setState(() => _provinceCode = province.code),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _localityController,
              maxLength: maxOriginLocalityLength,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.recipeOriginLocalityLabel,
                hintText: l10n.recipeOriginLocalityHint,
                prefixIcon: const Icon(Icons.location_city_outlined),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
          ],
          const Divider(),
          RadioGroup<String>(
            groupValue: _communityCode,
            onChanged: (code) {
              if (code != null) _selectCommunity(code);
            },
            child: Column(
              children: [
                for (final item in spainCommunities)
                  RadioListTile<String>(
                    value: item.code,
                    title: Text(item.name),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                  ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: FilledButton.icon(
            onPressed: community == null ? null : _confirm,
            icon: const Icon(Icons.place_outlined),
            label: Text(l10n.recipeOriginConfirm),
          ),
        ),
      ),
    );
  }
}

/// Form row showing the recipe origin; tapping opens the map picker.
class RecipeOriginTile extends StatelessWidget {
  const RecipeOriginTile({
    super.key,
    required this.origin,
    required this.onChanged,
    this.enabled = true,
  });

  final RecipeOrigin? origin;
  final ValueChanged<RecipeOrigin?> onChanged;
  final bool enabled;

  Future<void> _pick(BuildContext context) async {
    final pick = await showRecipeOriginPicker(context, initial: origin);
    if (pick != null) onChanged(pick.origin);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: ListTile(
        enabled: enabled,
        leading: Icon(
          origin == null ? Icons.map_outlined : Icons.place,
          color: theme.colorScheme.primary,
        ),
        title: Text(l10n.recipeOriginTitle),
        subtitle: Text(origin?.displayName ?? l10n.recipeOriginEmpty),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _pick(context),
      ),
    );
  }
}
