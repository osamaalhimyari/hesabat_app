import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/injections/injection.dart';
import '/routes/routes_names.dart';
import '../bloc/contact_form/contact_form_cubit.dart';
import '../bloc/contact_form/contact_form_state.dart';

class AddContactPage extends StatelessWidget {
  const AddContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ContactFormCubit>(
      create: (_) => sl<ContactFormCubit>(),
      child: const _AddContactView(),
    );
  }
}

class _AddContactView extends StatefulWidget {
  const _AddContactView();

  @override
  State<_AddContactView> createState() => _AddContactViewState();
}

class _AddContactViewState extends State<_AddContactView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() ?? false) {
      context.read<ContactFormCubit>().submit(
        name: _name.text.trim(),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(TranslationKeys.addContact))),
      body: SafeArea(
        child: BlocConsumer<ContactFormCubit, ContactFormState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == ContactFormStatus.success) {
              context.pop();
            } else if (state.status == ContactFormStatus.failure) {
              context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown));
            }
          },
          builder: (context, state) {
            return Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  const SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.contacts_outlined),
                      title: Text(context.tr(TranslationKeys.importFromPhone)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.pushNamed(RoutesNames.importContacts),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.contactName)),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? context.tr(TranslationKeys.fieldRequired)
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                    decoration: InputDecoration(labelText: context.tr(TranslationKeys.phone)),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: state.submitting ? null : _submit,
                    child: state.submitting
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(context.tr(TranslationKeys.save)),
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
