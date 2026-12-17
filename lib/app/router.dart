import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/editor/editor_page.dart';
import '../features/favorites/favorites_page.dart';
import '../features/folders/folder_notes_page.dart';
import '../features/folders/folders_page.dart';
import '../features/home/home_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import 'app_shell.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

int? _parseQueryInt(String? value) {
  if (value == null) return null;
  return int.tryParse(value);
}

/// Roteador do aplicativo: shell com 4 abas + telas de tela cheia
/// (editor e busca).
GoRouter buildRouter() {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchPage(),
      ),
      GoRoute(
        path: '/notes/new',
        builder: (context, state) => EditorPage(
          initialFolderId: _parseQueryInt(state.uri.queryParameters['folderId']),
        ),
      ),
      GoRoute(
        path: '/notes/:noteId',
        builder: (context, state) => EditorPage(
          noteId: _parseQueryInt(state.pathParameters['noteId']),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/folders',
                builder: (context, state) => const FoldersPage(),
                routes: [
                  GoRoute(
                    path: 'unsorted',
                    builder: (context, state) =>
                        const FolderNotesPage(folderId: null),
                  ),
                  GoRoute(
                    path: ':folderId',
                    builder: (context, state) => FolderNotesPage(
                      folderId: _parseQueryInt(
                        state.pathParameters['folderId'],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const FavoritesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
