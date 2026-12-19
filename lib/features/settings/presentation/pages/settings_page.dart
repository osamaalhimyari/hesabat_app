import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/constants/currencies.dart';
import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/features/auth/presentation/bloc/auth/auth_cubit.dart';
import '/features/categories/presentation/bloc/categories_cubit.dart';
import '/features/categories/presentation/bloc/categories_state.dart';
import '/features/statements/presentation/bloc/statements_cubit.dart';
import '/features/statements/presentation/widgets/years_section.dart';
import '/injections/injection.dart';
import '/logic/localization/locale_cubit.dart';
import '/logic/theme/theme_cubit.dart';
import '../bloc/settings/settings_cubit.dart';
import '../bloc/settings/settings_state.dart';

/// Settings — language, theme, default currency, account info, and log out.
/// Language and theme are read/written directly on their HydratedCubits; the
/// default currency round-trips through the API via [SettingsCubit].
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SettingsCubit>(
      // Also refresh the archived years listed in the Years section.
      create: (_) {
        sl<StatementsCubit>().load();
        return sl<SettingsCubit>();
      },
      child: const _SettingsView(),
    );
  }
}

class _SettingsView extends StatelessWidget {
  const _SettingsView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(TranslationKeys.settings))),
      body: SafeArea(
        child: BlocListener<SettingsCubit, SettingsState>(
          listenWhen: (p, c) => p.status != c.status,
          listener: (context, state) {
            if (state.status == SettingsStatus.failure) {
              context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown));
            }
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: const [
              _SectionHeader(TranslationKeys.preferences),
              _LanguageTile(),
              _ThemeTile(),
              _CurrencyTile(),
              Divider(height: 24),
              _SectionHeader(TranslationKeys.categories),
              _CategoriesSection(),
              Divider(height: 24),
              _SectionHeader(TranslationKeys.years),
              YearsSection(),
              Divider(height: 24),
              _SectionHeader(TranslationKeys.account),
              _AccountTiles(),
              Divider(height: 24),
              _LogoutTile(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.labelKey);
  final String labelKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
      child: Text(
        context.tr(labelKey).toUpperCase(),
        style: context.text.labelMedium?.copyWith(
          color: context.colors.primary,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _LanguageTile extends StatelessWidget {
  const _LanguageTile();

  @override
  Widget build(BuildContext context) {
    final code = context.watch<LocaleCubit>().state.locale.languageCode;
    return ListTile(
      leading: const Icon(Icons.translate),
      title: Text(context.tr(TranslationKeys.language)),
      trailing: SegmentedButton<String>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 'ar', label: Text('عربي')),
          ButtonSegment(value: 'en', label: Text('EN')),
        ],
        selected: {code == 'ar' ? 'ar' : 'en'},
        onSelectionChanged: (s) => sl<LocaleCubit>().setLocale(Locale(s.first)),
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile();

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ThemeCubit>().state.mode;
    return ListTile(
      leading: const Icon(Icons.brightness_6_outlined),
      title: Text(context.tr(TranslationKeys.theme)),
      trailing: DropdownButton<ThemeMode>(
        value: mode,
        underline: const SizedBox.shrink(),
        onChanged: (m) => m == null ? null : sl<ThemeCubit>().setMode(m),
        items: [
          DropdownMenuItem(value: ThemeMode.system, child: Text(context.tr(TranslationKeys.themeSystem))),
          DropdownMenuItem(value: ThemeMode.light, child: Text(context.tr(TranslationKeys.themeLight))),
          DropdownMenuItem(value: ThemeMode.dark, child: Text(context.tr(TranslationKeys.themeDark))),
        ],
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile();

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleCubit>().state.locale.languageCode;
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        return ListTile(
          leading: const Icon(Icons.payments_outlined),
          title: Text(context.tr(TranslationKeys.defaultCurrency)),
          subtitle: Text(context.tr(TranslationKeys.defaultCurrencyNote)),
          isThreeLine: true,
          trailing: state.isSaving
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${state.defaultCurrency} · ${currencyName(state.defaultCurrency, lang)}',
                      style: context.text.bodyMedium?.copyWith(color: context.colors.primary),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
          onTap: state.isSaving
              ? null
              : () async {
                  final picked = await _showCurrencyPicker(context, state.defaultCurrency, lang);
                  if (picked != null && context.mounted) {
                    await context.read<SettingsCubit>().setDefaultCurrency(picked);
                  }
                },
        );
      },
    );
  }
}

/// Manages the user's transaction categories: lists them with delete icons and
/// an "Add category" row that opens a name dialog. Owns its own [CategoriesCubit].
class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CategoriesCubit>(
      create: (_) => sl<CategoriesCubit>()..load(),
      child: BlocConsumer<CategoriesCubit, CategoriesState>(
        listenWhen: (p, c) => p.status != c.status && c.status == CategoriesStatus.failure,
        listener: (context, state) =>
            context.showSnack(context.tr(state.errorKey ?? TranslationKeys.errorUnknown)),
        builder: (context, state) {
          final cubit = context.read<CategoriesCubit>();
          return Column(
            children: [
              if (state.status == CategoriesStatus.loading && state.categories.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                )
              else if (state.categories.isEmpty)
                ListTile(
                  dense: true,
                  title: Text(
                    context.tr(TranslationKeys.noCategories),
                    style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                )
              else
                ...state.categories.map(
                  (c) => ListTile(
                    leading: const Icon(Icons.label_outline),
                    title: Text(c.name),
                    trailing: IconButton(
                      icon: Icon(Icons.delete_outline, color: context.colors.error),
                      onPressed: () => cubit.remove(c.id),
                    ),
                  ),
                ),
              ListTile(
                leading: Icon(Icons.add, color: context.colors.primary),
                title: Text(
                  context.tr(TranslationKeys.addCategory),
                  style: context.text.bodyLarge?.copyWith(color: context.colors.primary),
                ),
                onTap: () async {
                  final name = await _showAddCategoryDialog(context);
                  if (name != null && name.trim().isNotEmpty) await cubit.add(name);
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<String?> _showAddCategoryDialog(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(context.tr(TranslationKeys.addCategory)),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 64,
        decoration: InputDecoration(
          labelText: context.tr(TranslationKeys.categoryName),
          border: const OutlineInputBorder(),
        ),
        onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.tr(TranslationKeys.cancel)),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          child: Text(context.tr(TranslationKeys.add)),
        ),
      ],
    ),
  );
}

class _AccountTiles extends StatelessWidget {
  const _AccountTiles();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthCubit>().state.user;
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text(context.tr(TranslationKeys.fullName)),
          subtitle: Text(
            (user?.fullName?.isNotEmpty ?? false) ? user!.fullName! : '—',
          ),
        ),
        ListTile(
          leading: const Icon(Icons.email_outlined),
          title: Text(context.tr(TranslationKeys.email)),
          subtitle: Text(user?.email ?? '—'),
        ),
      ],
    );
  }
}

class _LogoutTile extends StatelessWidget {
  const _LogoutTile();

  @override
  Widget build(BuildContext context) {
    final error = context.colors.error;
    return ListTile(
      leading: Icon(Icons.logout, color: error),
      title: Text(
        context.tr(TranslationKeys.logout),
        style: context.text.bodyLarge?.copyWith(color: error),
      ),
      onTap: () async {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            content: Text(context.tr(TranslationKeys.logoutConfirm)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.tr(TranslationKeys.cancel)),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: TextButton.styleFrom(foregroundColor: error),
                child: Text(context.tr(TranslationKeys.logout)),
              ),
            ],
          ),
        );
        if ((confirmed ?? false) && context.mounted) {
          // AuthCubit flips to unauthenticated → the router redirects to /login.
          await context.read<AuthCubit>().logout();
        }
      },
    );
  }
}

/// A searchable bottom-sheet picker over [kCurrencies]. Returns the chosen ISO
/// code, or null if dismissed.
Future<String?> _showCurrencyPicker(BuildContext context, String current, String lang) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => _CurrencyPickerSheet(current: current, lang: lang),
  );
}

class _CurrencyPickerSheet extends StatefulWidget {
  const _CurrencyPickerSheet({required this.current, required this.lang});
  final String current;
  final String lang;

  @override
  State<_CurrencyPickerSheet> createState() => _CurrencyPickerSheetState();
}

class _CurrencyPickerSheetState extends State<_CurrencyPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = kCurrencies.where((c) {
      if (q.isEmpty) return true;
      return c.code.toLowerCase().contains(q) ||
          c.nameEn.toLowerCase().contains(q) ||
          c.nameAr.contains(_query.trim());
    }).toList(growable: false);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: context.tr(TranslationKeys.searchCurrency),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final c = items[i];
                    final selected = c.code == widget.current;
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: context.colors.primary.withValues(alpha: 0.12),
                        child: Text(
                          c.code,
                          style: context.text.labelSmall?.copyWith(color: context.colors.primary),
                        ),
                      ),
                      title: Text(c.name(widget.lang)),
                      subtitle: Text(c.code),
                      trailing: selected ? Icon(Icons.check, color: context.colors.primary) : null,
                      onTap: () => Navigator.of(context).pop(c.code),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
