import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/core/utils/money_formatter.dart';
import '../../domain/entities/contact.dart';

/// One row in the home contacts list: avatar (initials), name/phone, and a
/// color-coded balance chip (green = owes you, red = you owe).
class ContactTile extends StatelessWidget {
  const ContactTile({super.key, required this.contact, this.onTap});

  final Contact contact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final balance = contact.primaryBalance;

    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: context.colors.primary.withValues(alpha: 0.14),
        child: Text(
          _initials(contact.name),
          style: context.text.titleSmall?.copyWith(
            color: context.colors.primary,
          ),
        ),
      ),
      title: Text(contact.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: contact.phone != null ? Text(contact.phone!) : null,
      trailing: _BalanceChip(contact: contact, balance: balance),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }
}

class _BalanceChip extends StatelessWidget {
  const _BalanceChip({required this.contact, required this.balance});

  final Contact contact;
  final dynamic balance; // CurrencyBalance?

  @override
  Widget build(BuildContext context) {
    // "My money with him" (custody/أمانة) — shown whenever nonzero, even when
    // the debt itself is settled.
    final held = contact.primaryHeld;
    final heldLine = (held == null || held.balanceMinor == 0)
        ? null
        : Text(
            '${MoneyFormatter.formatWithCurrency(held.balanceMinor, held.currency)}'
            ' · ${context.tr(TranslationKeys.holdDeposit)}'
            '${contact.held.length > 1 ? ' • +${contact.held.length - 1}' : ''}',
            style: context.text.bodySmall?.copyWith(color: context.colors.tertiary),
          );

    if (balance == null || balance.balanceMinor == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.tr(TranslationKeys.settled), style: context.text.bodySmall),
          ?heldLine,
        ],
      );
    }
    final owedToUser = balance.balanceMinor > 0;
    final color = owedToUser ? context.semantic.success : context.colors.error;
    final label = owedToUser ? TranslationKeys.owesYou : TranslationKeys.youOwe;
    final amount = MoneyFormatter.formatWithCurrency(
      balance.balanceMinor.abs(),
      balance.currency,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(amount, style: context.text.titleSmall?.copyWith(color: color)),
        Text(
          context.tr(label) +
              (contact.hasMultipleCurrencies
                  ? ' • +${contact.outstanding.length - 1}'
                  : ''),
          style: context.text.bodySmall?.copyWith(color: color),
        ),
        ?heldLine,
      ],
    );
  }
}
