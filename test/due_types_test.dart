import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/features/summary/domain/entities/currency_summary.dart';
import 'package:hesabat_app/features/transactions/domain/entities/transaction.dart';
import 'package:hesabat_app/features/transactions/domain/entities/transaction_type.dart';

/// A due records a debt for money that never changed hands (the unpaid part of
/// a salary, goods taken on credit). The rule that makes them worth having:
/// they move the debt ledger and leave the cash wallet completely alone.
Transaction _tx(TxType type, int minor) => Transaction(
  id: 1,
  ledgerId: 3,
  contactId: 5,
  contactName: 'Manager',
  type: type,
  amountMinor: minor,
  amountDisplay: '${minor / 100}',
  currency: 'USD',
  occurredAt: DateTime(2026, 8, 3),
);

void main() {
  group('due types', () {
    test('never touch the cash wallet', () {
      // The whole point. A -1 here would silently drain the wallet by money
      // the user never handed over — the bug that motivated these types.
      expect(TxType.dueToMe.cashSign, 0);
      expect(TxType.dueFromMe.cashSign, 0);
    });

    test('move the debt ledger in the expected direction', () {
      expect(TxType.dueToMe.debtSign, 1, reason: 'he owes me more');
      expect(TxType.dueFromMe.debtSign, -1, reason: 'I owe him more');
    });

    test('never touch custody balances', () {
      expect(TxType.dueToMe.holdSign, 0);
      expect(TxType.dueFromMe.holdSign, 0);
    });

    test('count as debt types (so a person is required) but not hold types', () {
      expect(TxType.dueToMe.isDebtType, isTrue);
      expect(TxType.dueFromMe.isDebtType, isTrue);
      expect(TxType.dueToMe.isHoldType, isFalse);
      expect(TxType.dueToMe.isDueType, isTrue);
      expect(TxType.lend.isDueType, isFalse);
    });

    test('are excluded from money-moved totals', () {
      // Ledger footers sum what physically moved; a due moved nothing.
      expect(TxType.dueToMe.movesMoney, isFalse);
      expect(TxType.dueFromMe.movesMoney, isFalse);
      expect(TxType.lend.movesMoney, isTrue);
      expect(TxType.holdSpend.movesMoney, isTrue, reason: 'held money still moved');
    });

    test('are placed on screen by debt direction, not money flow', () {
      expect(TxType.dueToMe.flowSign, 0, reason: 'no money moved');
      expect(TxType.dueToMe.displaySign, 1, reason: 'still a row in my favour');
      expect(TxType.dueFromMe.displaySign, -1);
      // Money-moving types are unaffected.
      expect(TxType.lend.displaySign, -1, reason: 'cash left the wallet');
      expect(TxType.holdSpend.displaySign, -1, reason: 'held money was consumed');
    });

    test('round-trip through the wire format', () {
      expect(TxType.dueToMe.apiValue, 'due_to_me');
      expect(TxType.dueFromMe.apiValue, 'due_from_me');
      expect(TxType.fromString('due_to_me'), TxType.dueToMe);
      expect(TxType.fromString('due_from_me'), TxType.dueFromMe);
      final tx = _tx(TxType.dueToMe, 10000);
      expect(Transaction.fromJson(tx.toJson()), tx);
    });
  });

  group('the salary case: earn 500, receive 400', () {
    final entries = [_tx(TxType.receipt, 40000), _tx(TxType.dueToMe, 10000)];

    int sum(int Function(Transaction) f) => entries.fold(0, (a, t) => a + f(t));

    test('the wallet gains only what was actually paid', () {
      expect(sum((t) => t.cashSignedMinor), 40000);
    });

    test('the manager owes the remaining 100', () {
      expect(sum((t) => t.signedMinor), 10000);
    });

    test('a repayment later settles it without double-counting', () {
      final settled = [...entries, _tx(TxType.repaymentReceived, 10000)];
      // Cash catches up to the full 500 and the debt closes to zero.
      expect(settled.fold(0, (a, t) => a + t.cashSignedMinor), 50000);
      expect(settled.fold(0, (a, t) => a + t.signedMinor), 0);
    });

    test('recording it as a lend would have been wrong', () {
      // Regression guard: the pre-existing behaviour the due type replaces.
      final wrong = [_tx(TxType.receipt, 40000), _tx(TxType.lend, 10000)];
      expect(
        wrong.fold(0, (a, t) => a + t.cashSignedMinor),
        30000,
        reason: 'lend drains the wallet for money that never left it',
      );
    });
  });

  test('CurrencySummary carries the due totals through the cache', () {
    const summary = CurrencySummary(
      currency: 'USD',
      lendMinor: 0,
      borrowMinor: 0,
      receiptMinor: 40000,
      expenseMinor: 0,
      dueToMeMinor: 10000,
      dueFromMeMinor: 0,
      netMinor: 10000,
      direction: 'owed_to_user',
    );
    expect(CurrencySummary.fromJson(summary.toJson()), summary);
    expect(summary.isEmpty, isFalse, reason: 'a due alone is not an empty account');
    // Dues are not cash: they must stay out of the received/gave figures.
    expect(summary.receivedMinor, 40000);
    expect(summary.gaveMinor, 0);
  });
}
