import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/models/app_settings.dart';
import '../core/providers.dart';
import 'router.dart';
import 'theme.dart';

/// Aplica o [AppThemeMode] escolhido pelo usuário ao [ThemeMode] do Material.
ThemeMode _themeModeOf(AppThemeMode mode) {
  return switch (mode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };
}

class NotelyApp extends ConsumerStatefulWidget {
  const NotelyApp({super.key});

  @override
  ConsumerState<NotelyApp> createState() => _NotelyAppState();
}

class _NotelyAppState extends ConsumerState<NotelyApp> {
  late final GoRouter _router = buildRouter();

  @override
  void initState() {
    super.initState();
    // Remove imagens órfãs deixadas por falhas anteriores ao abrir o app.
    Future.microtask(() async {
      try {
        await ref.read(notesRepositoryProvider).cleanupOrphanFiles();
      } catch (_) {
        // Limpeza é melhor-esforço: nunca deve impedir a abertura do app.
      }
    });
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    return MaterialApp.router(
      title: 'Notely',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: _themeModeOf(settings.themeMode),
      routerConfig: _router,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FlutterQuillLocalizations.delegate,
      ],
    );
  }
}
