import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '/core/extensions/context_extensions.dart';
import '/core/localization/translation_keys.dart';
import '/features/transactions/presentation/bloc/transactions/transactions_cubit.dart';
import '/features/transactions/presentation/bloc/transactions/transactions_state.dart';
import '/features/transactions/presentation/widgets/ledger_table.dart';
import '/injections/injection.dart';

/// Read-only view of a single (usually archived) ledger's table.
class LedgerViewPage extends StatelessWidget {
  const LedgerViewPage({super.key, required this.ledgerId, required this.currency, this.title});

  final int ledgerId;
  final String currency;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionsCubit>(
      create: (_) => sl<TransactionsCubit>()..load(ledgerId),
      child: Scaffold(
        appBar: AppBar(title: Text(title ?? context.tr(TranslationKeys.archivedLedgers))),
        body: BlocBuilder<TransactionsCubit, TransactionsState>(
          builder: (context, state) {
            if (state.isLoading && state.transactions.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == TransactionsStatus.failure && state.transactions.isEmpty) {
              return Center(child: Text(context.tr(state.errorKey ?? TranslationKeys.errorUnknown)));
            }
            return LedgerTable(
              transactions: state.transactions,
              currency: currency,
              openingMinor: state.openingMinor,
            );
          },
        ),
      ),
    );
  }
}
