import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import 'button_spinner.dart';

/// Email + password, with a toggle between "Sign in" and "Create account".
class EmailSignInForm extends StatefulWidget {
  const EmailSignInForm({super.key});

  @override
  State<EmailSignInForm> createState() => _EmailSignInFormState();
}

class _EmailSignInFormState extends State<EmailSignInForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _createAccount = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().signInWithEmail(
      email: _email.text,
      password: _password.text,
      createAccount: _createAccount,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthCubit>().state;
    final busy = state is AuthLoading;
    final loading = state is AuthLoading && state.method == AuthMethod.email;

    return Form(
      key: _formKey,
      // AutofillGroup lets password managers fill both fields at once.
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: Strings.email,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)
                    ? null
                    : Strings.emailInvalid;
              },
            ),
            const SizedBox(height: Gap.m),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: Strings.password,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? Strings.showPassword
                      : Strings.hidePassword,
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) =>
                  (value ?? '').length < 6 ? Strings.passwordTooShort : null,
            ),
            const SizedBox(height: Gap.l),
            FilledButton(
              onPressed: busy ? null : _submit,
              child: loading
                  ? const ButtonSpinner()
                  : Text(
                      _createAccount ? Strings.createAccount : Strings.signIn,
                    ),
            ),
            const SizedBox(height: Gap.xs),
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() => _createAccount = !_createAccount),
              child: Text(
                _createAccount ? Strings.haveAccount : Strings.needAccount,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
