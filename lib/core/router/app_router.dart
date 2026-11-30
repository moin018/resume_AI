import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/ai/presentation/screens/analyzer_screen.dart';
import '../../features/ai/presentation/screens/careers_screen.dart';
import '../../features/ai/presentation/screens/chat_screen.dart';
import '../../features/ai/presentation/screens/cover_letter_screen.dart';
import '../../features/ai/presentation/screens/improver_screen.dart';
import '../../features/ai/presentation/screens/linkedin_screen.dart';
import '../../features/ai/presentation/screens/matcher_screen.dart';
import '../../features/ai/presentation/screens/skills_screen.dart';
import '../../features/ai/presentation/tools_screen.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/documents/presentation/documents_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/resume/presentation/compare_screen.dart';
import '../../features/resume/presentation/export_screen.dart';
import '../../features/resume/presentation/import_screen.dart';
import '../../features/resume/presentation/resume_detail_screen.dart';
import '../../features/resume/presentation/resume_editor_screen.dart';
import '../../features/resume/presentation/resume_list_screen.dart';
import '../../features/resume/presentation/templates_screen.dart';
import '../../features/resume/presentation/versions_screen.dart';
import '../widgets/state_views.dart';
import 'app_shell.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// Query parameter used to open an AI tool with a resume preselected.
String? _resumeParam(GoRouterState s) => s.uri.queryParameters['resume'];

final routerProvider = Provider<GoRouter>((ref) {
  // Tells GoRouter to re-run `redirect` whenever the sign-in state changes.
  final authChanges = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, __) => authChanges.value++);
  ref.onDispose(authChanges.dispose);

  const authPaths = {Routes.login, Routes.register, Routes.forgotPassword};

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (auth.isLoading) {
        return location == Routes.splash ? null : Routes.splash;
      }
      final signedIn = auth.valueOrNull != null;
      if (location == Routes.splash) return signedIn ? Routes.home : Routes.login;
      if (!signedIn && !authPaths.contains(location)) return Routes.login;
      if (signedIn && authPaths.contains(location)) return Routes.home;
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: EmptyView(
        icon: Icons.search_off,
        title: 'Page not found',
        message: 'That page does not exist.',
        actionLabel: 'Go home',
        onAction: () => context.go(Routes.home),
      ),
    ),
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (_, __) => const Scaffold(body: LoadingView()),
      ),
      GoRoute(path: Routes.login, builder: (_, __) => const LoginScreen()),
      GoRoute(path: Routes.register, builder: (_, __) => const RegisterScreen()),
      GoRoute(path: Routes.forgotPassword, builder: (_, __) => const ForgotPasswordScreen()),

      // Templates are reachable from several places, so they live at the root.
      GoRoute(
        path: Routes.templates,
        parentNavigatorKey: _rootKey,
        builder: (_, s) => TemplatesScreen(resumeId: _resumeParam(s)),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(navigationShell: shell),
        branches: [
          // 1. Home
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.home, builder: (_, __) => const HomeScreen()),
          ]),

          // 2. My Resumes (detail screens cover the bottom bar)
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.resumes,
              builder: (_, __) => const ResumeListScreen(),
              routes: [
                // 'new' and 'import' must come before ':id'.
                GoRoute(
                  path: 'new',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const ResumeEditorScreen(),
                ),
                GoRoute(
                  path: 'import',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const ImportScreen(),
                ),
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => ResumeDetailScreen(resumeId: s.pathParameters['id']!),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: _rootKey,
                      builder: (_, s) => ResumeEditorScreen(resumeId: s.pathParameters['id']),
                    ),
                    GoRoute(
                      path: 'versions',
                      parentNavigatorKey: _rootKey,
                      builder: (_, s) => VersionsScreen(resumeId: s.pathParameters['id']!),
                    ),
                    GoRoute(
                      path: 'compare',
                      parentNavigatorKey: _rootKey,
                      builder: (_, s) => CompareScreen(
                        resumeId: s.pathParameters['id']!,
                        fromId: s.uri.queryParameters['a'],
                        toId: s.uri.queryParameters['b'],
                      ),
                    ),
                    GoRoute(
                      path: 'export',
                      parentNavigatorKey: _rootKey,
                      builder: (_, s) => ExportScreen(resumeId: s.pathParameters['id']!),
                    ),
                  ],
                ),
              ],
            ),
          ]),

          // 3. AI Tools
          StatefulShellBranch(routes: [
            GoRoute(
              path: Routes.tools,
              builder: (_, __) => const ToolsScreen(),
              routes: [
                GoRoute(
                  path: 'analyzer',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => AnalyzerScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'improver',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => ImproverScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'matcher',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => MatcherScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'cover-letter',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => CoverLetterScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'linkedin',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => LinkedInScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'skills',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => SkillsScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'careers',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => CareersScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'chat',
                  parentNavigatorKey: _rootKey,
                  builder: (_, s) => ChatScreen(resumeId: _resumeParam(s)),
                ),
                GoRoute(
                  path: 'documents',
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const DocumentsScreen(),
                ),
              ],
            ),
          ]),

          // 4. Profile
          StatefulShellBranch(routes: [
            GoRoute(path: Routes.profile, builder: (_, __) => const ProfileScreen()),
          ]),
        ],
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
