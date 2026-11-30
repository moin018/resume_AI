import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/visuals.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../resume/domain/resume.dart';
import '../../resume/presentation/resume_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final profile = ref.watch(profileProvider).valueOrNull;
    final resumes = ref.watch(resumesProvider);

    final name = (profile?.displayName.isNotEmpty ?? false)
        ? profile!.displayName
        : (user?.displayName ?? '');
    final firstName = name.trim().split(' ').first;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncValueView<List<Resume>>(
          value: resumes,
          onRetry: () => ref.invalidate(resumesProvider),
          builder: (list) {
            final scored = list.where((r) => r.lastScore != null).toList();
            return ListView(
              children: [
                ResponsiveBody(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _TopBar(
                        greeting: _greeting(),
                        name: firstName,
                        onAvatar: () => context.go(Routes.profile),
                      ),
                      AppSpacing.gapLg,
                      _Hero(
                        scored: scored.isEmpty ? null : scored.first,
                        hasResumes: list.isNotEmpty,
                      ),
                      AppSpacing.gapLg,
                      Row(
                        children: [
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.add_rounded,
                              color: AppColors.blue,
                              label: 'New resume',
                              onTap: () => context.push(Routes.resumeNew),
                            ),
                          ),
                          AppSpacing.gapMd,
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.upload_file_rounded,
                              color: AppColors.violet,
                              label: 'Import PDF',
                              onTap: () => context.push(Routes.resumeImport),
                            ),
                          ),
                          AppSpacing.gapMd,
                          Expanded(
                            child: _QuickAction(
                              icon: Icons.chat_bubble_rounded,
                              color: AppColors.teal,
                              label: 'Ask AI',
                              onTap: () => context.push(Routes.chat),
                            ),
                          ),
                        ],
                      ),
                      if (list.isNotEmpty) ...[
                        AppSpacing.gapXl,
                        _SectionHeader(
                          title: 'Your resumes',
                          action: 'See all',
                          onAction: () => context.go(Routes.resumes),
                        ),
                        AppSpacing.gapMd,
                        SizedBox(
                          height: 196,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            itemCount: list.length > 6 ? 6 : list.length,
                            separatorBuilder: (_, __) => AppSpacing.gapMd,
                            itemBuilder: (context, i) => _ResumeCard(
                              resume: list[i],
                              onTap: () => context.push(Routes.resumeDetail(list[i].id)),
                            ),
                          ),
                        ),
                      ],
                      AppSpacing.gapXl,
                      _SectionHeader(
                        title: 'Improve your resume',
                        action: 'All tools',
                        onAction: () => context.go(Routes.tools),
                      ),
                      AppSpacing.gapMd,
                      Row(
                        children: [
                          Expanded(
                            child: _ToolShortcut(
                              icon: Icons.analytics_rounded,
                              color: AppColors.blue,
                              title: 'Analyze',
                              subtitle: 'Score and fixes',
                              onTap: () => context.push(Routes.analyzer),
                            ),
                          ),
                          AppSpacing.gapMd,
                          Expanded(
                            child: _ToolShortcut(
                              icon: Icons.auto_fix_high_rounded,
                              color: AppColors.violet,
                              title: 'Improve',
                              subtitle: 'Sharper wording',
                              onTap: () => context.push(Routes.improver),
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.gapMd,
                      Row(
                        children: [
                          Expanded(
                            child: _ToolShortcut(
                              icon: Icons.compare_arrows_rounded,
                              color: AppColors.teal,
                              title: 'Match a job',
                              subtitle: 'See what is missing',
                              onTap: () => context.push(Routes.matcher),
                            ),
                          ),
                          AppSpacing.gapMd,
                          Expanded(
                            child: _ToolShortcut(
                              icon: Icons.mail_rounded,
                              color: AppColors.amber,
                              title: 'Cover letter',
                              subtitle: 'Tailored to the role',
                              onTap: () => context.push(Routes.coverLetter),
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.gapXl,
                      const NoticeBanner(
                        icon: Icons.verified_user_outlined,
                        message: 'ResumeAI only rewrites what you have really done. It never invents '
                            'jobs, skills or numbers, and it flags anything it is unsure about.',
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.greeting, required this.name, required this.onAvatar});

  final String greeting;
  final String name;
  final VoidCallback onAvatar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(name.isEmpty ? 'Welcome back' : name, style: theme.textTheme.headlineSmall),
            ],
          ),
        ),
        InkWell(
          onTap: onAvatar,
          customBorder: const CircleBorder(),
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: const BoxDecoration(gradient: AppGradients.hero, shape: BoxShape.circle),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ),
        ),
      ],
    );
  }
}

/// The one bold element of the app: a navy gradient with a stack of paper sheets.
class _Hero extends StatelessWidget {
  const _Hero({required this.scored, required this.hasResumes});

  final Resume? scored;
  final bool hasResumes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onDark = theme.textTheme;
    final r = scored;

    final String headline;
    final String body;
    final String cta;
    final VoidCallback onCta;
    if (r != null) {
      headline = '${r.lastScore}';
      body = r.scoreIsStale
          ? '${r.title}\nEdited since this score. Analyze again.'
          : '${r.title}\nLatest AI score estimate';
      cta = r.scoreIsStale ? 'Analyze again' : 'Open resume';
      onCta = r.scoreIsStale
          ? () => context.push(Routes.withResume(Routes.analyzer, r.id))
          : () => context.push(Routes.resumeDetail(r.id));
    } else if (hasResumes) {
      headline = 'Find out where you stand';
      body = 'Run the analyzer to get a score estimate, strengths and what to fix first.';
      cta = 'Analyze a resume';
      onCta = () => context.push(Routes.analyzer);
    } else {
      headline = 'Build a resume that gets read';
      body = 'Start from scratch, or import a PDF and let AI tighten the wording.';
      cta = 'Create resume';
      onCta = () => context.push(Routes.resumeNew);
    }

    return Container(
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        boxShadow: AppShadows.hero,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              bottom: -34,
              child: Transform.rotate(angle: 0.08, child: const PaperStack(size: 96)),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (r != null)
                    Text(
                      headline,
                      style: onDark.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 56,
                        height: 1.0,
                        letterSpacing: -2,
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        headline,
                        style: onDark.headlineSmall?.copyWith(color: Colors.white, fontSize: 26),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 200),
                    child: Text(
                      body,
                      style: onDark.bodyMedium?.copyWith(color: Colors.white.withAlpha(205)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: onCta,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.navy,
                      minimumSize: const Size(0, 46),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                    ),
                    child: Text(cta),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Surface(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg, horizontal: AppSpacing.sm),
      child: Column(
        children: [
          IconTile(icon: icon, color: color, size: 42),
          const SizedBox(height: AppSpacing.sm + 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action, required this.onAction});

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        TextButton(onPressed: onAction, child: Text(action)),
      ],
    );
  }
}

/// A resume shown as a small paper page with its title underneath.
class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.resume, required this.onTap});

  final Resume resume;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 150,
      child: Surface(
        onTap: onTap,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 112,
              width: double.infinity,
              color: AppColors.ice,
              alignment: Alignment.center,
              child: const PaperThumb(width: 62),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    resume.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'v${resume.versionCount}  •  ${formatDate(resume.updatedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolShortcut extends StatelessWidget {
  const _ToolShortcut({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Surface(
      onTap: onTap,
      child: Row(
        children: [
          IconTile(icon: icon, color: color, size: 40),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
