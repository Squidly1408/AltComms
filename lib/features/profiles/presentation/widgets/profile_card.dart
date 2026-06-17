import 'dart:io';

import 'package:flutter/material.dart';

import '../../../profiles/domain/entities/profile.dart';
import '../../../../core/theme/app_spacing.dart';

class ProfileCard extends StatelessWidget {
  final Profile profile;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  const ProfileCard({
    super.key,
    required this.profile,
    required this.isActive,
    required this.onTap,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label:
          '${profile.name}, ${profile.type.name} profile${isActive ? ', active' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: isActive
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          border: Border.all(
            color: isActive
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: isActive ? 2.5 : 1,
          ),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: theme.colorScheme.primary.withAlpha(0x33),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: Padding(
              padding: AppInsets.card,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 8,
                children: [
                  // Avatar
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: isActive
                            ? theme.colorScheme.primary
                            : theme.colorScheme.secondaryContainer,
                        backgroundImage: profile.avatarPath != null &&
                                File(profile.avatarPath!).existsSync()
                            ? FileImage(File(profile.avatarPath!))
                            : null,
                        child: profile.avatarPath != null &&
                                File(profile.avatarPath!).existsSync()
                            ? null
                            : Text(
                                profile.name.characters.firstOrNull?.toUpperCase() ?? '?',
                                style: TextStyle(
                                  color: isActive
                                      ? theme.colorScheme.onPrimary
                                      : theme.colorScheme.onSecondaryContainer,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                      if (isActive)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.tertiary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: theme.colorScheme.surface, width: 2),
                            ),
                            child: Icon(
                              Icons.check,
                              size: 10,
                              color: theme.colorScheme.onTertiary,
                            ),
                          ),
                        ),
                    ],
                  ),

                  // Name
                  Text(
                    profile.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: isActive
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Type badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusFull),
                    ),
                    child: Text(
                      _typeLabel(profile.type),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _typeLabel(ProfileType t) => switch (t) {
        ProfileType.child => 'Child',
        ProfileType.adult => 'Adult',
        ProfileType.therapist => 'Therapist',
        ProfileType.parent => 'Parent',
        ProfileType.teacher => 'Teacher',
      };
}
