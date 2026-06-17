import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:altcomms/features/profiles/domain/entities/profile.dart';
import 'package:altcomms/features/profiles/presentation/widgets/profile_card.dart';

// ── Helper ────────────────────────────────────────────────────────────────────

Profile makeProfile({
  String name = 'Alice',
  ProfileType type = ProfileType.child,
  bool isActive = false,
}) {
  final now = DateTime(2024);
  return Profile(
    id: 1,
    uuid: 'profile-uuid',
    name: name,
    type: type,
    language: 'en',
    colorScheme: ProfileColorScheme.standard,
    fontScale: 1.0,
    accessMethod: AccessMethod.touch,
    isActive: isActive,
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrap(Widget child) => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 160,
          height: 200,
          child: child,
        ),
      ),
    );

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('ProfileCard', () {
    testWidgets('renders profile name', (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(name: 'Alice'),
            isActive: false,
            onTap: () {},
          ),
        ),
      );
      expect(find.text('Alice'), findsOneWidget);
    });

    testWidgets('shows active indicator (check icon) when isActive is true',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(isActive: true),
            isActive: true,
            onTap: () {},
          ),
        ),
      );
      // The active badge uses Icons.check.
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('does not show active indicator when isActive is false',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(isActive: false),
            isActive: false,
            onTap: () {},
          ),
        ),
      );
      expect(find.byIcon(Icons.check), findsNothing);
    });

    testWidgets('fires onTap callback when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(),
            isActive: false,
            onTap: () => tapped = true,
          ),
        ),
      );
      await tester.tap(find.byType(ProfileCard));
      expect(tapped, isTrue);
    });

    testWidgets('shows correct type badge label for each ProfileType',
        (tester) async {
      const expected = {
        ProfileType.child: 'Child',
        ProfileType.adult: 'Adult',
        ProfileType.therapist: 'Therapist',
        ProfileType.parent: 'Parent',
        ProfileType.teacher: 'Teacher',
      };

      for (final entry in expected.entries) {
        await tester.pumpWidget(
          _wrap(
            ProfileCard(
              profile: makeProfile(type: entry.key),
              isActive: false,
              onTap: () {},
            ),
          ),
        );
        expect(
          find.text(entry.value),
          findsOneWidget,
          reason: '${entry.key} should show "${entry.value}"',
        );
      }
    });

    testWidgets('avatar shows first letter of name when no avatarPath',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(name: 'Bob'),
            isActive: false,
            onTap: () {},
          ),
        ),
      );
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('has accessible semantics label with active suffix',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(name: 'Carol', type: ProfileType.adult),
            isActive: true,
            onTap: () {},
          ),
        ),
      );

      final semantics = tester.getSemantics(find.byType(ProfileCard));
      expect(semantics.label, contains('Carol'));
      expect(semantics.label, contains('active'));
    }, semanticsEnabled: true);

    testWidgets('has accessible semantics label without active suffix',
        (tester) async {
      await tester.pumpWidget(
        _wrap(
          ProfileCard(
            profile: makeProfile(name: 'Dave', type: ProfileType.adult),
            isActive: false,
            onTap: () {},
          ),
        ),
      );

      final semantics = tester.getSemantics(find.byType(ProfileCard));
      expect(semantics.label, contains('Dave'));
      expect(semantics.label, isNot(contains('active')));
    }, semanticsEnabled: true);
  });
}
