import 'package:flutter/material.dart';

/// Button that opens a filter picker. Shows the selection as a removable chip
/// once there is one.
class FilterOptionButton extends StatelessWidget {
  const FilterOptionButton({
    required this.icon,
    required this.selectedIcon,
    required this.placeholderLabel,
    required this.selectedLabel,
    required this.onPressed,
    required this.onCleared,
    super.key,
  });

  static const _filterColor = Color(0xFF1B5E20);

  final IconData icon;
  final IconData selectedIcon;
  final String placeholderLabel;
  final String? selectedLabel;
  final VoidCallback onPressed;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    if (selectedLabel != null) {
      return InputChip(
        avatar: Icon(selectedIcon, size: 18, color: Colors.white),
        label: Text(
          selectedLabel!,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        onPressed: onPressed,
        onDeleted: onCleared,
        backgroundColor: _filterColor,
        deleteIconColor: Colors.white,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      );
    }

    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(placeholderLabel),
      style: FilledButton.styleFrom(
        backgroundColor: _filterColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
