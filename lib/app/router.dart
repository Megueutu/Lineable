import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/features/dev/catalog_screen.dart';

import 'package:lineable/features/folder/folder_screen.dart';
import 'package:lineable/features/home/home_screen.dart';
import 'package:lineable/features/note/note_screen.dart';
import 'package:lineable/features/search/search_screen.dart';
import 'package:lineable/features/settings/settings_screen.dart';
import 'package:lineable/features/space/space_screen.dart';

/// Route paths. Notes use their global id; Spaces and folders their path.
abstract final class Routes {
  static const home = '/';
  static const settings = '/settings';
  static const catalog = '/dev/catalog';
  static const search = '/search';
  static String space(String id) => '/space/${Uri.encodeComponent(id)}';
  static String note(String id) => '/note/${Uri.encodeComponent(id)}';
  static String folder(String id) => '/folder/${Uri.encodeComponent(id)}';
}

GoRouter buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const HomeScreen(),
        routes: [
          if (kDebugMode)
            GoRoute(
              path: 'dev/catalog',
              builder: (context, state) => const CatalogScreen(),
            ),
          GoRoute(
            path: 'search',
            builder: (context, state) => const SearchScreen(),
          ),
          GoRoute(
            path: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: 'space/:id',
            builder: (context, state) =>
                SpaceScreen(spaceId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'note/:id',
            builder: (context, state) =>
                NoteScreen(noteId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'folder/:id',
            builder: (context, state) =>
                FolderScreen(folderId: state.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
}
