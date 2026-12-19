import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/features/dashboard/presentation/bloc/dashboard_cubit.dart';
import '/features/dashboard/presentation/widgets/dashboard_header.dart';
import '/features/statements/presentation/bloc/statements_cubit.dart';
import '/features/statements/presentation/widgets/year_switcher.dart';
import '/injections/injection.dart';
import '/routes/routes_names.dart';
import '../bloc/contacts_list/contacts_list_cubit.dart';
import '../bloc/contacts_list/contacts_list_state.dart';
import '../widgets/contact_tile.dart';

/// Home — a dashboard of balance circles above the contacts list.
class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ContactsListCubit>(
          create: (_) {
            // Which years exist (drives the year switcher in the app bar).
            sl<StatementsCubit>().load();
            return sl<ContactsListCubit>()..load();
          },
        ),
        BlocProvider<DashboardCubit>(create: (_) => sl<DashboardCubit>()..load()),
      ],
      child: const _ContactsView(),
    );
  }
}

class _ContactsView extends StatelessWidget {
  const _ContactsView();

  Future<void> _refreshAll(BuildContext context) async {
    await Future.wait([
      context.read<ContactsListCubit>().refresh(),
      context.read<DashboardCubit>().refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    // Every figure on Home depends on the year on screen — reload on a switch.
    return BlocListener<StatementsCubit, StatementsState>(
      listenWhen: (p, c) => p.selection != c.selection || p.currentStart != c.currentStart,
      listener: (context, _) => _refreshAll(context),
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(TranslationKeys.contactsTitle)),
        actions: [
          const YearSwitcherButton(),
          IconButton(
            tooltip: context.tr(TranslationKeys.settings),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.pushNamed(RoutesNames.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await context.pushNamed(RoutesNames.addContact);
          if (context.mounted) await _refreshAll(context);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: Text(context.tr(TranslationKeys.addContact)),
      ),
      body: RefreshIndicator(
        onRefresh: () => _refreshAll(context),
        child: Column(
          children: [
            const ArchivedYearBanner(),
            const DashboardHeader(),
            const Divider(height: 1),
            Expanded(
              child: BlocBuilder<ContactsListCubit, ContactsListState>(
                builder: (context, state) {
                  if (state.isLoading && state.contacts.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state.status == ContactsListStatus.failure && state.contacts.isEmpty) {
                    return _Message(
                      text: context.tr(state.errorKey ?? TranslationKeys.errorUnknown),
                      actionLabel: context.tr(TranslationKeys.retry),
                      onAction: () => _refreshAll(context),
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
                          if (context.mounted) await _refreshAll(context);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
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
        const SizedBox(height: 100),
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
