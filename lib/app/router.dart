import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/features/dev/catalog_screen.dart';

import 'package:lineable/features/folder/folder_screen.dart';
import 'package:lineable/features/home/home_screen.dart';
import 'package:lineable/features/line/timeline_screen.dart';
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

  /// A Space; [line] (Line id) opens it with that Line in focus.
  static String space(String id, {String? line}) =>
      '/space/${Uri.encodeComponent(id)}'
      '${line == null ? '' : '?line=${Uri.encodeQueryComponent(line)}'}';

  /// A note; [line] (Line file path) shows previous/next along that Line.
  static String note(String id, {String? line}) =>
      '/note/${Uri.encodeComponent(id)}'
      '${line == null ? '' : '?line=${Uri.encodeQueryComponent(line)}'}';

  /// Vertical timeline of a Line (by `.line.md` path).
  static String line(String path) => '/line/${Uri.encodeComponent(path)}';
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
            builder: (context, state) => SpaceScreen(
              spaceId: state.pathParameters['id']!,
              initialLine: state.uri.queryParameters['line'],
            ),
          ),
          GoRoute(
            path: 'note/:id',
            builder: (context, state) => NoteScreen(
              noteId: state.pathParameters['id']!,
              linePath: state.uri.queryParameters['line'],
            ),
          ),
          GoRoute(
            path: 'line/:path',
            builder: (context, state) =>
                TimelineScreen(linePath: state.pathParameters['path']!),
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
