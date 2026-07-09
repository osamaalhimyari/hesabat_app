import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/injections/injection.dart';
import '/logic/localization/locale_cubit.dart';
import '/routes/routes_names.dart';
import '../bloc/contacts_list/contacts_list_cubit.dart';
import '../bloc/contacts_list/contacts_list_state.dart';
import '../widgets/contact_tile.dart';

/// Home — the list of contacts, each with its outstanding balance.
class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ContactsListCubit>(
      create: (_) => sl<ContactsListCubit>()..load(),
      child: const _ContactsView(),
    );
  }
}

class _ContactsView extends StatelessWidget {
  const _ContactsView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ContactsListCubit>();

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(TranslationKeys.contactsTitle)),
        actions: [
          IconButton(
            tooltip: 'AR / EN',
            icon: const Icon(Icons.translate),
            onPressed: () => sl<LocaleCubit>().toggle(),
          ),
          IconButton(
            tooltip: context.tr(TranslationKeys.logout),
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthCubit>().logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.pushNamed(RoutesNames.addContact);
          await cubit.refresh();
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(context.tr(TranslationKeys.addContact)),
      ),
      body: RefreshIndicator(
        onRefresh: cubit.refresh,
        child: BlocBuilder<ContactsListCubit, ContactsListState>(
          builder: (context, state) {
            if (state.isLoading && state.contacts.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == ContactsListStatus.failure && state.contacts.isEmpty) {
              return _Message(
                text: context.tr(state.errorKey ?? TranslationKeys.errorUnknown),
                actionLabel: context.tr(TranslationKeys.retry),
                onAction: cubit.refresh,
              );
            }
            if (state.contacts.isEmpty) {
              return _Message(text: context.tr(TranslationKeys.noContacts));
            }
            return ListView.separated(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: state.contacts.length,
              separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
              itemBuilder: (_, i) {
                final contact = state.contacts[i];
                return ContactTile(
                  contact: contact,
                  onTap: () async {
                    await context.pushNamed(
                      RoutesNames.contactDetail,
                      pathParameters: {'contactId': '${contact.id}'},
                      extra: contact,
                    );
                    await cubit.refresh();
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 140),
        Icon(Icons.people_outline, size: 56, color: context.colors.outline),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Text(text, textAlign: TextAlign.center, style: context.text.bodyMedium),
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: 16),
          Center(
            child: OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ),
        ],
      ],
    );
  }
}
