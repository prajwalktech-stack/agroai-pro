import 'package:flutter/material.dart';
import 'translated_text.dart';

/// A set of commonly used widgets with built-in translation support
/// These widgets make it easy to build multilingual UIs

/// AppBar with automatic title translation
class TranslatedAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? elevation;
  final PreferredSizeWidget? bottom;

  const TranslatedAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.backgroundColor,
    this.foregroundColor,
    this.elevation,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: TranslatedText(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      actions: actions,
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      elevation: elevation,
      bottom: bottom,
    );
  }

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0.0));
}

/// Button with translated label
class TranslatedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonStyle? style;
  final Widget? icon;
  final bool isElevated;
  final bool isOutlined;
  final bool isText;

  const TranslatedButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style,
    this.icon,
    this.isElevated = false,
    this.isOutlined = false,
    this.isText = false,
  });

  /// Create an elevated button with translation
  const TranslatedButton.elevated({
    super.key,
    required this.label,
    this.onPressed,
    this.style,
    this.icon,
  }) : isElevated = true,
       isOutlined = false,
       isText = false;

  /// Create an outlined button with translation
  const TranslatedButton.outlined({
    super.key,
    required this.label,
    this.onPressed,
    this.style,
    this.icon,
  }) : isElevated = false,
       isOutlined = true,
       isText = false;

  /// Create a text button with translation
  const TranslatedButton.text({
    super.key,
    required this.label,
    this.onPressed,
    this.style,
    this.icon,
  }) : isElevated = false,
       isOutlined = false,
       isText = true;

  @override
  Widget build(BuildContext context) {
    final child = icon != null
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [icon!, const SizedBox(width: 8), TranslatedText(label)],
          )
        : TranslatedText(label);

    if (isElevated) {
      return ElevatedButton(onPressed: onPressed, style: style, child: child);
    } else if (isOutlined) {
      return OutlinedButton(onPressed: onPressed, style: style, child: child);
    } else if (isText) {
      return TextButton(onPressed: onPressed, style: style, child: child);
    } else {
      return FilledButton(onPressed: onPressed, style: style, child: child);
    }
  }
}

/// Floating Action Button with translated tooltip and label
class TranslatedFAB extends StatelessWidget {
  final String? label;
  final String? tooltip;
  final VoidCallback? onPressed;
  final Widget icon;
  final bool isExtended;

  const TranslatedFAB({
    super.key,
    this.label,
    this.tooltip,
    required this.onPressed,
    required this.icon,
    this.isExtended = false,
  });

  /// Create an extended FAB with icon and label
  const TranslatedFAB.extended({
    super.key,
    required this.label,
    this.tooltip,
    required this.onPressed,
    required this.icon,
  }) : isExtended = true;

  @override
  Widget build(BuildContext context) {
    if (isExtended && label != null) {
      return FloatingActionButton.extended(
        onPressed: onPressed,
        icon: icon,
        label: TranslatedText(label!),
        tooltip: tooltip,
      );
    } else {
      return FloatingActionButton(
        onPressed: onPressed,
        tooltip: tooltip,
        child: icon,
      );
    }
  }
}

/// Dialog with translated title and content
class TranslatedDialog extends StatelessWidget {
  final String title;
  final String content;
  final List<Widget>? actions;

  const TranslatedDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: TranslatedText(
        title,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      content: TranslatedText(content),
      actions: actions,
    );
  }
}

/// List tile with translated title and subtitle
class TranslatedListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  const TranslatedListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: TranslatedText(title),
      subtitle: subtitle != null ? TranslatedText(subtitle!) : null,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
      enabled: enabled,
    );
  }
}

/// Snackbar with translated message
void showTranslatedSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 4),
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: TranslatedText(message),
      duration: duration,
      action: action,
    ),
  );
}

/// Card with translated title and content
class TranslatedCard extends StatelessWidget {
  final String title;
  final String? content;
  final Widget? child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  const TranslatedCard({
    super.key,
    required this.title,
    this.content,
    this.child,
    this.onTap,
    this.padding,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TranslatedText(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (content != null) ...[
                const SizedBox(height: 8),
                TranslatedText(content!),
              ],
              if (child != null) ...[const SizedBox(height: 12), child!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Chip with translated label
class TranslatedChip extends StatelessWidget {
  final String label;
  final Widget? avatar;
  final VoidCallback? onDeleted;
  final Color? backgroundColor;
  final Color? labelColor;

  const TranslatedChip({
    super.key,
    required this.label,
    this.avatar,
    this.onDeleted,
    this.backgroundColor,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: TranslatedText(label, style: TextStyle(color: labelColor)),
      avatar: avatar,
      onDeleted: onDeleted,
      backgroundColor: backgroundColor,
    );
  }
}

/// Text form field with translated label and hint
class TranslatedTextField extends StatelessWidget {
  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscureText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int? maxLines;
  final int? minLines;

  const TranslatedTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.validator,
    this.keyboardType,
    this.obscureText = false,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
    this.minLines,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLines: maxLines,
      minLines: minLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
