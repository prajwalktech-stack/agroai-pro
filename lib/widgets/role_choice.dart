import 'package:flutter/material.dart';
import '../app/local_store.dart';

/// A reusable selectable role card matching the style used on RoleSelectionScreen.
class RoleChoice extends StatefulWidget {
  final String roleKey;
  final String title;
  final String description;
  final IconData icon;
  final bool initiallySelected;
  final ValueChanged<String?>?
  onSelected; // emits roleKey when selected, null when unselected

  const RoleChoice({
    super.key,
    required this.roleKey,
    required this.title,
    required this.description,
    required this.icon,
    this.initiallySelected = false,
    this.onSelected,
  });

  @override
  State<RoleChoice> createState() => _RoleChoiceState();
}

class _RoleChoiceState extends State<RoleChoice> {
  late bool _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initiallySelected;
  }

  Future<void> _toggle() async {
    setState(() => _selected = !_selected);
    if (_selected) {
      await LocalStore.setUserRole(widget.roleKey);
      widget.onSelected?.call(widget.roleKey);
    } else {
      await LocalStore.clearUserRole();
      widget.onSelected?.call(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return InkWell(
      onTap: _toggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.06)
              : Colors.white,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              widget.icon,
              size: 18,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey[700],
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  widget.description,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: Colors.black54),
                ),
              ],
            ),
            if (selected) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.check_circle,
                color: Theme.of(context).colorScheme.primary,
                size: 18,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
