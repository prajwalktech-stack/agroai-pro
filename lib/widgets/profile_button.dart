import 'dart:io';

import 'package:flutter/material.dart';
import '../app/local_store.dart';

/// A small profile button that shows the user's avatar and optionally name.
/// It listens to LocalStore.profileNotifier to update reactively.
class ProfileButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool showName;
  const ProfileButton({super.key, this.onPressed, this.showName = false});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, dynamic>?>(
      valueListenable: LocalStore.profileNotifier,
      builder: (context, profile, _) {
        final name = (profile?['name'] as String?) ?? '';
        final photo = (profile?['photo'] as String?) ?? '';
        final contact =
            (profile?['phone'] as String?) ??
            (profile?['email'] as String?) ??
            '';
        final avatar = CircleAvatar(
          radius: 16,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          backgroundImage: (photo.isNotEmpty)
              ? (photo.startsWith('http')
                    ? NetworkImage(photo)
                    : FileImage(File(photo)) as ImageProvider)
              : null,
          child: photo.isEmpty ? const Icon(Icons.person, size: 18) : null,
        );

        if (showName && (name.isNotEmpty || contact.isNotEmpty)) {
          final label = name.isNotEmpty ? name : contact;
          return TextButton.icon(
            onPressed: onPressed,
            icon: avatar,
            label: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          );
        }

        return IconButton(
          onPressed: onPressed,
          icon: avatar,
          tooltip: name.isNotEmpty ? name : 'Profile',
        );
      },
    );
  }
}
