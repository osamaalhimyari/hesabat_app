import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/injections/injection.dart';
import '../bloc/import_contacts/import_contacts_cubit.dart';
import '../bloc/import_contacts/import_contacts_state.dart';
import '../widgets/device_contact_tile.dart';

/// Import contacts from the device address book: rationale → permission →
/// searchable multi-select → import. The permission path never dead-ends —
/// manual add always remains one tap away.
class ImportContactsPage extends StatelessWidget {
  const ImportContactsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ImportContactsCubit>(
      create: (_) => sl<ImportContactsCubit>(),
      child: const _ImportContactsView(),
    );
  }
}

class _ImportContactsView extends StatelessWidget {
  const _ImportContactsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(TranslationKeys.importContactsTitle))),
      bottomNavigationBar: const _ImportBar(),
      body: SafeArea(
        child: BlocConsumer<ImportContactsCubit, ImportContactsState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == ImportStatus.success) {
              final msg = context
                  .tr(TranslationKeys.importResult)
                  .replaceAll('{imported}', '${state.imported}')
                  .replaceAll('{skipped}', '${state.skipped}');
              context.showSnack(msg);
              context.pop();
            } else if (state.status == ImportStatus.failure) {
              context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown));
            }
          },
          builder: (context, state) {
            switch (state.status) {
              case ImportStatus.initial:
                return const _RationaleView();
              case ImportStatus.requestingPermission:
              case ImportStatus.loading:
                return const Center(child: CircularProgressIndicator());
              case ImportStatus.permissionDenied:
                return const _PermissionView(canOpenSettings: false);
              case ImportStatus.permissionPermanentlyDenied:
                return const _PermissionView(canOpenSettings: true);
              case ImportStatus.ready:
              case ImportStatus.importing:
              case ImportStatus.success:
              case ImportStatus.failure:
                return const _ContactsListView();
            }
          },
        ),
      ),
    );
  }
}

/// Store-policy-friendly rationale shown *before* the OS permission prompt.
class _RationaleView extends StatelessWidget {
  const _RationaleView();

  @override
  Widget build(BuildContext context) {
    return _CenteredMessage(
      icon: Icons.contacts_outlined,
      text: context.tr(TranslationKeys.contactsPermissionRationale),
      primaryLabel: context.tr(TranslationKeys.grantContactsAccess),
      onPrimary: () => context.read<ImportContactsCubit>().start(),
      secondaryLabel: context.tr(TranslationKeys.manualAddInstead),
      onSecondary: () => context.pop(),
    );
  }
}

class _PermissionView extends StatelessWidget {
  const _PermissionView({required this.canOpenSettings});
  final bool canOpenSettings;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImportContactsCubit>();
    return _CenteredMessage(
      icon: Icons.lock_outline,
      text: context.tr(TranslationKeys.contactsPermissionDenied),
      primaryLabel: canOpenSettings
          ? context.tr(TranslationKeys.openSettings)
          : context.tr(TranslationKeys.tryAgain),
      onPrimary: canOpenSettings ? cubit.openSettings : cubit.start,
      secondaryLabel: context.tr(TranslationKeys.manualAddInstead),
      onSecondary: () => context.pop(),
    );
  }
}

class _ContactsListView extends StatelessWidget {
  const _ContactsListView();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImportContactsCubit>();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            onChanged: cubit.setQuery,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.tr(TranslationKeys.search),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        const _SelectionBar(),
        Expanded(
          child: BlocBuilder<ImportContactsCubit, ImportContactsState>(
            buildWhen: (p, c) =>
                p.devices != c.devices || p.selectedIds != c.selectedIds || p.query != c.query,
            builder: (context, state) {
              final visible = state.visible;
              if (visible.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      context.tr(TranslationKeys.noDeviceContacts),
                      textAlign: TextAlign.center,
                      style: context.text.bodyMedium,
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: visible.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 72),
                itemBuilder: (_, i) {
                  final c = visible[i];
                  return DeviceContactTile(
                    contact: c,
                    selected: state.selectedIds.contains(c.id),
                    onTap: () => cubit.toggle(c.id),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The persistent bottom "Import (N)" action. Only shown once contacts are
/// loaded; hidden on the rationale/permission screens.
class _ImportBar extends StatelessWidget {
  const _ImportBar();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ImportContactsCubit, ImportContactsState>(
      buildWhen: (p, c) => p.status != c.status || p.selectedIds != c.selectedIds,
      builder: (context, state) {
        final onList = state.status == ImportStatus.ready ||
            state.status == ImportStatus.importing ||
            state.status == ImportStatus.failure;
        if (!onList) return const SizedBox.shrink();

        final importing = state.status == ImportStatus.importing;
        final count = state.selectedCount;
        final label = '${context.tr(TranslationKeys.importAction)} ($count)';
        return SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: (count == 0 || importing)
                  ? null
                  : () => context.read<ImportContactsCubit>().importSelected(),
              child: importing
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(label),
            ),
          ),
        );
      },
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ImportContactsCubit>();
    return BlocBuilder<ImportContactsCubit, ImportContactsState>(
      buildWhen: (p, c) =>
          p.selectedIds != c.selectedIds || p.devices != c.devices || p.query != c.query,
      builder: (context, state) {
        final label = context
            .tr(TranslationKeys.nSelected)
            .replaceAll('{count}', '${state.selectedCount}');
        final allSelected = state.allVisibleSelected;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 0),
          child: Row(
            children: [
              Text(label, style: context.text.bodyMedium),
              const Spacer(),
              TextButton(
                onPressed: allSelected ? cubit.clearAll : cubit.selectAllVisible,
                child: Text(
                  context.tr(allSelected ? TranslationKeys.clearAll : TranslationKeys.selectAll),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A reusable centered message with up to two actions (used by the rationale
/// and permission screens).
class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.text,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final String text;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: context.colors.primary),
            const SizedBox(height: 20),
            Text(text, textAlign: TextAlign.center, style: context.text.bodyLarge),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: onPrimary, child: Text(primaryLabel)),
            ),
            if (secondaryLabel != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
