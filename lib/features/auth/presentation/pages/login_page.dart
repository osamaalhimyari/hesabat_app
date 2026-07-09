import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/constants/app_constants.dart';
import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/routes/routes_names.dart';
import '../bloc/auth/auth_cubit.dart';
import '../bloc/auth/auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      context.read<AuthCubit>().login(_email.text.trim(), _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listenWhen: (p, c) => c.errorKey != null && p.errorKey != c.errorKey,
          listener: (context, state) => context.showSnack(context.tr(state.errorKey!)),
          builder: (context, state) {
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  const SizedBox(height: 56),
                  Icon(Icons.account_balance_wallet_rounded, size: 48, color: context.colors.primary),
                  const SizedBox(height: 20),
                  Text(AppConstants.appName, style: context.text.headlineMedium),
                  const SizedBox(height: 4),
                  Text(context.tr(TranslationKeys.loginTitle), style: context.text.bodyMedium),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.email)),
                    validator: (v) => _emailValidator(context, v),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.password)),
                    validator: (v) => (v == null || v.isEmpty)
                        ? context.tr(TranslationKeys.fieldRequired)
                        : null,
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: state.submitting ? null : _submit,
                    child: state.submitting
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(context.tr(TranslationKeys.loginCta)),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: state.submitting ? null : () => context.pushNamed(RoutesNames.signup),
                    child: Text(context.tr(TranslationKeys.noAccountPrompt)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String? _emailValidator(BuildContext context, String? v) {
  final value = v?.trim() ?? '';
  if (value.isEmpty) return context.tr(TranslationKeys.fieldRequired);
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  return ok ? null : context.tr(TranslationKeys.emailInvalid);
}
