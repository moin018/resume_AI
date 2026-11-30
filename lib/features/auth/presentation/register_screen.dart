import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/dialogs.dart';
import '../../profile/presentation/profile_providers.dart';
import 'auth_providers.dart';
import 'auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await ref.read(authRepositoryProvider).register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
          );
      // Create the profile document. AI consent starts as "not given".
      await ref
          .read(profileRepositoryProvider)
          .saveProfile(user.uid, displayName: _name.text, targetRole: '');
    } catch (e) {
      if (mounted) showErrorSnack(context, e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBack: true,
      title: 'Create your account',
      subtitle: 'Your resumes are private and only visible to you.',
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            AppTextField(
              controller: _name,
              label: 'Full name',
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              validator: (v) => Validators.required(v, label: 'Name'),
            ),
            AppSpacing.gapLg,
            AppTextField(
              controller: _email,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              validator: Validators.email,
            ),
            AppSpacing.gapLg,
            AppTextField(
              controller: _password,
              label: 'Password (8+ characters)',
              obscureText: true,
              textInputAction: TextInputAction.next,
              validator: Validators.password,
            ),
            AppSpacing.gapLg,
            AppTextField(
              controller: _confirm,
              label: 'Confirm password',
              obscureText: true,
              textInputAction: TextInputAction.done,
              validator: (v) => v == _password.text ? null : 'Passwords do not match',
            ),
            AppSpacing.gapXl,
            AppButton(label: 'Create account', onPressed: _submit, loading: _loading),
          ],
        ),
      ),
    );
  }
}
