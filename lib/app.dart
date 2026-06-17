import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'features/settings/presentation/providers/settings_provider.dart';

class AltCommsApp extends ConsumerWidget {
  const AltCommsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final fontScale = ref.watch(fontScaleProvider);
    final themeIdx = ref.watch(themeModeIndexProvider);
    ref.watch(dyslexiaFontProvider); // triggers theme rebuild when font changes

    // Resolve light and dark themes based on current settings
    final lightTheme = ref.watch(resolvedThemeProvider(Brightness.light));
    final darkTheme = ref.watch(resolvedThemeProvider(Brightness.dark));

    // For high-contrast and calm: override both light and dark to the same theme
    final effectiveLight = (themeIdx == 3 || themeIdx == 4)
        ? ref.watch(resolvedThemeProvider(Brightness.light))
        : lightTheme;
    final effectiveDark = (themeIdx == 3 || themeIdx == 4)
        ? ref.watch(resolvedThemeProvider(Brightness.dark))
        : darkTheme;

    return MediaQuery(
      // Apply user's font scale on top of system scale
      data: MediaQueryData.fromView(
        WidgetsBinding.instance.platformDispatcher.views.first,
      ).copyWith(
        textScaler: TextScaler.linear(fontScale),
      ),
      child: MaterialApp.router(
        title: 'AltComms',
        debugShowCheckedModeBanner: false,

        // Theming
        theme: effectiveLight,
        darkTheme: effectiveDark,
        themeMode: themeMode,

        // Routing
        routerConfig: router,

        // Localisation
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('es'),
          Locale('fr'),
          Locale('de'),
          Locale('it'),
          Locale('pt'),
          Locale('ar'),
          Locale('zh'),
          Locale('ja'),
          Locale('ko'),
        ],

        // Global scroll behaviour — prevents overscroll glow on AAC boards
        scrollBehavior: _AltCommsScrollBehavior(),
      ),
    );
  }
}

class _AltCommsScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child; // Suppress overscroll glow — distracting for AAC users
  }
}
