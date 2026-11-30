import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_mapper.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/dialogs.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/visuals.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/user_profile.dart';
import 'profile_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _exporting = false;
  bool _deleting = false;

  Future<void> _editProfile(UserProfile profile) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EditProfileSheet(profile: profile),
    );
    if (saved == true && mounted) showSnack(context, 'Profile updated');
  }

  Future<void> _toggleConsent(bool value) async {
    final uid = ref.read(uidProvider);
    try {
      await ref.read(profileRepositoryProvider).setAiConsent(uid, value);
      if (mounted) {
        showSnack(context, value ? 'AI processing allowed' : 'AI processing turned off');
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    }
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final data = await ref.read(profileRepositoryProvider).exportAllData(ref.read(uidProvider));
      final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(data));
      await Share.shareXFiles([
        XFile.fromData(bytes, mimeType: 'application/json', name: 'resumeai-export.json'),
      ], subject: 'My ResumeAI data');
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await confirmDialog(context,
        title: 'Sign out?', message: 'You can sign back in at any time.', confirmLabel: 'Sign out');
    if (!ok) return;
    await ref.read(authRepositoryProvider).signOut();
  }

  Future<void> _deleteAccount() async {
    final ok = await confirmDialog(
      context,
      title: 'Delete account?',
      message: 'This permanently deletes your account, all resumes, versions and saved '
          'documents. This cannot be undone.',
      confirmLabel: 'Continue',
      destructive: true,
    );
    if (!ok || !mounted) return;

    final password = await promptDialog(
      context,
      title: 'Confirm your password',
      hint: 'Password',
      confirmLabel: 'Delete forever',
      obscure: true,
    );
    if (password == null || password.isEmpty || !mounted) return;

    setState(() => _deleting = true);
    try {
      final auth = ref.read(authRepositoryProvider);
      await auth.reauthenticate(password);
      await auth.deleteAccount();
      // Auth state becomes signed-out, so the router moves to the login screen.
    } catch (e) {
      if (!mounted) return;
      final failure = toFailure(e);
      showSnack(
        context,
        failure.code == AppFailure.reauthRequired
            ? 'Please try again and re-enter your password.'
            : failure.message,
        error: true,
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Text('Profile', style: Theme.of(context).textTheme.headlineSmall),
      ),
      body: AsyncValueView<UserProfile>(
        value: profileAsync,
        onRetry: () => ref.invalidate(profileProvider),
        builder: (profile) {
          final name = profile.displayName.isNotEmpty
              ? profile.displayName
              : (user?.displayName ?? 'Your name');
          return ListView(
            children: [
              ResponsiveBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.xl - 4),
                      decoration: BoxDecoration(
                        gradient: AppGradients.hero,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusHero),
                        boxShadow: AppShadows.hero,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white24,
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : '?',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(color: Colors.white),
                                ),
                                Text(
                                  user?.email ?? '',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: Colors.white70),
                                ),
                                if (profile.targetRole.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                                    child: Pill(
                                      label: profile.targetRole,
                                      background: Colors.white24,
                                      foreground: Colors.white,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit profile',
                            icon: const Icon(Icons.edit_outlined, color: Colors.white),
                            onPressed: () => _editProfile(profile),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapLg,
                    SectionCard(
                      title: 'Privacy',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Allow AI processing'),
                            subtitle: const Text(
                              'Lets ResumeAI send text you choose to the AI provider through '
                              'our secure server. Turn off to disable all AI tools.',
                            ),
                            value: profile.aiConsent,
                            onChanged: _toggleConsent,
                          ),
                          const Divider(),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Your resumes are stored in your private account space. '
                            'API keys never live in this app. AI chat messages are not saved.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          AppSpacing.gapLg,
                          AppButton(
                            label: 'Export my data (JSON)',
                            icon: Icons.download_outlined,
                            secondary: true,
                            loading: _exporting,
                            onPressed: _export,
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapLg,
                    SectionCard(
                      title: 'Account',
                      child: Column(
                        children: [
                          AppButton(
                            label: 'Sign out',
                            icon: Icons.logout,
                            secondary: true,
                            onPressed: _signOut,
                          ),
                          AppSpacing.gapMd,
                          AppButton(
                            label: 'Delete account and data',
                            icon: Icons.delete_forever_outlined,
                            secondary: true,
                            loading: _deleting,
                            onPressed: _deleteAccount,
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.gapLg,
                    Text(
                      'ResumeAI gives AI-generated suggestions that can be wrong. '
                      'Scores are estimates, not hiring predictions.',
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  const _EditProfileSheet({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name =
      TextEditingController(text: widget.profile.displayName);
  late final TextEditingController _role =
      TextEditingController(text: widget.profile.targetRole);
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _role.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .saveProfile(ref.read(uidProvider), displayName: _name.text, targetRole: _role.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        showErrorSnack(context, e);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              controller: _name,
              label: 'Full name',
              validator: (v) =>
                  Validators.required(v, label: 'Name') ?? Validators.maxLength(100)(v),
            ),
            AppSpacing.gapLg,
            AppTextField(
              controller: _role,
              label: 'Target role (optional)',
              hint: 'e.g. Junior Flutter Developer',
              maxLength: 120,
            ),
            AppSpacing.gapLg,
            AppButton(label: 'Save', onPressed: _save, loading: _saving),
          ],
        ),
      ),
    );
  }
}
