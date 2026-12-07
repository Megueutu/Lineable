import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lineable/design/tokens.dart';
import 'package:lineable/features/dev/catalog_screen.dart';
import 'package:lineable/features/folder/folder_screen.dart';
import 'package:lineable/features/home/home_screen.dart';
import 'package:lineable/features/line/timeline_screen.dart';
import 'package:lineable/features/note/note_screen.dart';
import 'package:lineable/features/search/search_screen.dart';
import 'package:lineable/features/settings/settings_screen.dart';
import 'package:lineable/features/space/space_screen.dart';
import 'package:material_ui/material_ui.dart';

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

/// Screen transition from `DESIGN.md` §7 (`base`: 240 ms easeOutCubic):
/// fade with a short upward slide.
Page<void> _page(GoRouterState state, Widget child) => CustomTransitionPage(
  key: state.pageKey,
  child: child,
  transitionDuration: Motion.base,
  reverseTransitionDuration: Motion.base,
  transitionsBuilder: (context, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: Motion.standard);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  },
);

GoRouter buildRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: Routes.home,
        pageBuilder: (context, state) => _page(state, const HomeScreen()),
        routes: [
          if (kDebugMode)
            GoRoute(
              path: 'dev/catalog',
              pageBuilder: (context, state) =>
                  _page(state, const CatalogScreen()),
            ),
          GoRoute(
            path: 'search',
            pageBuilder: (context, state) => _page(state, const SearchScreen()),
          ),
          GoRoute(
            path: 'settings',
            pageBuilder: (context, state) =>
                _page(state, const SettingsScreen()),
          ),
          GoRoute(
            path: 'space/:id',
            pageBuilder: (context, state) => _page(
              state,
              SpaceScreen(
                spaceId: state.pathParameters['id']!,
                initialLine: state.uri.queryParameters['line'],
              ),
            ),
          ),
          GoRoute(
            path: 'note/:id',
            pageBuilder: (context, state) => _page(
              state,
              NoteScreen(
                noteId: state.pathParameters['id']!,
                linePath: state.uri.queryParameters['line'],
              ),
            ),
          ),
          GoRoute(
            path: 'line/:path',
            pageBuilder: (context, state) => _page(
              state,
              TimelineScreen(linePath: state.pathParameters['path']!),
            ),
          ),
          GoRoute(
            path: 'folder/:id',
            pageBuilder: (context, state) => _page(
              state,
              FolderScreen(folderId: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
    ],
  );
}
