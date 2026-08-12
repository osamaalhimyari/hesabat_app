import 'package:flutter/material.dart';

import '/core/extensions/context_extensions.dart';
import '../../domain/entities/transaction_type.dart';

/// A single accent color per transaction type, shared by the type dot in the
/// ledger table, the feed row marker, and the form's note card.
Color txTypeColor(BuildContext context, TxType type) => switch (type) {
      TxType.lend => context.semantic.success,
      TxType.borrow => context.colors.error,
      TxType.receipt => context.semantic.info,
      TxType.expense => context.semantic.warning,
      TxType.repaymentReceived => context.semantic.success,
      TxType.repaymentMade => context.semantic.warning,
      // Custody family — visually distinct from both debt and plain cash.
      TxType.holdDeposit => context.colors.tertiary,
      TxType.holdWithdraw => context.semantic.info,
      TxType.holdSpend => context.semantic.warning,
      // Dues share the debt family's colors — same meaning for the balance,
      // only without the cash movement.
      TxType.dueToMe => context.semantic.success,
      TxType.dueFromMe => context.colors.error,
    };
