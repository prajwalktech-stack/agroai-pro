import 'package:flutter/material.dart';
import '../app/local_store.dart';

typedef RoleChanged = void Function(String? role);

/// Compact pill used for the welcome area (light green background, rounded).
class RolePill extends StatelessWidget {
  final String roleKey;
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  const RolePill({
    super.key,
    required this.roleKey,
    required this.label,
    this.icon,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? Colors.green[100] : Colors.green[50];
    final textColor = Colors.green[800];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: textColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small selector that shows multiple RolePills and persists selection.
class RoleSelector extends StatefulWidget {
  final List<Map<String, dynamic>> roles; // map contains roleKey, label, icon
  final RoleChanged? onChanged;

  const RoleSelector({super.key, required this.roles, this.onChanged});

  @override
  State<RoleSelector> createState() => _RoleSelectorState();
}

class _RoleSelectorState extends State<RoleSelector> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await LocalStore.getUserRole();
    if (!mounted) return;
    setState(() => _selected = r);
  }

  Future<void> _set(String roleKey) async {
    if (_selected == roleKey) {
      // toggle off
      await LocalStore.clearUserRole();
      _selected = null;
    } else {
      await LocalStore.setUserRole(roleKey);
      _selected = roleKey;
    }
    if (!mounted) return;
    setState(() {});
    widget.onChanged?.call(_selected);
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: widget.roles.map((r) {
        final key = r['roleKey'] as String;
        return RolePill(
          roleKey: key,
          label: r['label'] as String,
          icon: r['icon'] as IconData?,
          selected: _selected == key,
          onTap: () => _set(key),
        );
      }).toList(),
    );
  }
}
