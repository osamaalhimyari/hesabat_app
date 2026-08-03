import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/features/categories/domain/entities/category.dart';
import 'package:hesabat_app/features/contacts/domain/entities/contact.dart';
import 'package:hesabat_app/features/contacts/domain/entities/currency_balance.dart';
import 'package:hesabat_app/features/dashboard/domain/entities/overview.dart';
import 'package:hesabat_app/features/ledgers/domain/entities/ledger.dart';
import 'package:hesabat_app/features/summary/domain/entities/currency_summary.dart';
import 'package:hesabat_app/features/transactions/domain/entities/transaction.dart';
import 'package:hesabat_app/features/transactions/domain/entities/transaction_type.dart';

/// The hydrated caches persist entities via toJson/fromJson; these verify the
/// round-trips are lossless (Equatable makes the comparison structural).
void main() {
  test('Transaction round-trips a debt entry', () {
    final tx = Transaction(
      id: 7,
      ledgerId: 3,
      contactId: 5,
      contactName: 'Ali',
      type: TxType.lend,
      amountMinor: 12345,
      amountDisplay: '123.45',
      currency: 'EUR',
      occurredAt: DateTime(2026, 7, 12),
      note: 'lunch',
      attachmentUrl: null,
      categoryId: 4,
      categoryName: 'salary',
    );
    expect(Transaction.fromJson(tx.toJson()), tx);
  });

  test('Transaction round-trips a repayment entry', () {
    final tx = Transaction(
      id: 11,
      ledgerId: 3,
      contactId: 5,
      contactName: 'Ali',
      type: TxType.repaymentReceived,
      amountMinor: 500,
      amountDisplay: '5.00',
      currency: 'USD',
      occurredAt: DateTime(2026, 3, 4),
    );
    final back = Transaction.fromJson(tx.toJson());
    expect(back, tx);
    // Repayment moves the debt ledger but receipt/expense do not.
    expect(back.type.isDebtType, isTrue);
    expect(back.signedMinor, -500);
  });

  test('Transaction round-trips a personal entry (null ledger/contact)', () {
    final tx = Transaction(
      id: 9,
      type: TxType.expense,
      amountMinor: 500,
      amountDisplay: '5.00',
      currency: 'USD',
      occurredAt: DateTime(2026, 1, 2),
    );
    final back = Transaction.fromJson(tx.toJson());
    expect(back, tx);
    expect(back.isPersonal, isTrue);
    // receipt/expense never touch the debt ledger.
    expect(back.signedMinor, 0);
  });

  test('Overview round-trips multi-currency figures', () {
    const o = Overview(
      defaultCurrency: 'USD',
      cash: [CurrencyAmount(currency: 'USD', minor: -100), CurrencyAmount(currency: 'EUR', minor: 3000)],
      toPay: [CurrencyAmount(currency: 'USD', minor: 4000)],
      toReceive: [],
      netWorth: [CurrencyAmount(currency: 'USD', minor: 3900)],
    );
    expect(Overview.fromJson(o.toJson()), o);
  });

  test('Overview derives net worth when the cache predates the field', () {
    const o = Overview(
      defaultCurrency: 'USD',
      cash: [CurrencyAmount(currency: 'USD', minor: 5000)],
      toReceive: [CurrencyAmount(currency: 'USD', minor: 1000)],
      toPay: [CurrencyAmount(currency: 'USD', minor: 2000)],
      // netWorth omitted (stale cache) → derived = 5000 + 1000 − 2000.
    );
    expect(o.netWorthFor('USD'), 4000);
  });

  test('Contact round-trips with outstanding balances', () {
    const c = Contact(
      id: 2,
      name: 'Ali',
      phone: '+100',
      source: 'imported',
      outstanding: [CurrencyBalance(currency: 'USD', balanceMinor: 15000)],
    );
    expect(Contact.fromJson(c.toJson()), c);
  });

  test('Transaction round-trips a custody (held) entry', () {
    final tx = Transaction(
      id: 21,
      ledgerId: 6,
      contactId: 9,
      contactName: 'Omar',
      type: TxType.holdSpend,
      amountMinor: 2000,
      amountDisplay: '20.00',
      currency: 'USD',
      occurredAt: DateTime(2026, 7, 13),
    );
    final back = Transaction.fromJson(tx.toJson());
    expect(back, tx);
    // hold_spend: no debt, no cash — but it flows OUT of the held money.
    expect(back.type.isHoldType, isTrue);
    expect(back.type.debtSign, 0);
    expect(back.type.cashSign, 0);
    expect(back.type.flowSign, -1);
  });

  test('Overview round-trips held figures and counts them in net worth', () {
    const o = Overview(
      defaultCurrency: 'USD',
      cash: [CurrencyAmount(currency: 'USD', minor: 40000)],
      held: [CurrencyAmount(currency: 'USD', minor: 10000)],
      toReceive: [],
      toPay: [],
      // netWorth omitted → derived = 40000 + 0 − 0 + 10000.
    );
    expect(Overview.fromJson(o.toJson()), o);
    expect(o.heldFor('USD'), 10000);
    expect(o.netWorthFor('USD'), 50000);
  });

  test('Overview tolerates a stale cache without the held field', () {
    // A cache written before the custody feature has no `held` key.
    final stale = Overview.fromJson({
      'defaultCurrency': 'USD',
      'cash': [
        {'currency': 'USD', 'minor': 5000},
      ],
    });
    expect(stale.held, isEmpty);
    expect(stale.heldFor('USD'), 0);
    expect(stale.netWorthFor('USD'), 5000);
  });

  test('Contact round-trips held balances and tolerates their absence', () {
    const c = Contact(
      id: 3,
      name: 'Omar',
      outstanding: [],
      held: [CurrencyBalance(currency: 'USD', balanceMinor: 5000)],
    );
    expect(Contact.fromJson(c.toJson()), c);
    expect(c.primaryHeld?.balanceMinor, 5000);

    // A cache written before the custody feature has no `held` key.
    final stale = Contact.fromJson({'id': 3, 'name': 'Omar'});
    expect(stale.held, isEmpty);
    expect(stale.primaryHeld, isNull);
  });

  test('Ledger round-trips an active ledger with balances', () {
    final ledger = Ledger(
      id: 12,
      contactId: 3,
      title: 'Shop',
      currency: 'IQD',
      status: 'active',
      openedAt: DateTime(2026, 1, 9),
      balance: const [CurrencyBalance(currency: 'IQD', balanceMinor: -25000)],
    );
    final back = Ledger.fromJson(ledger.toJson());
    expect(back, ledger);
    expect(back.isActive, isTrue);
    expect(back.primaryBalance?.balanceMinor, -25000);
  });

  test('Ledger round-trips an archived ledger (closedAt set)', () {
    final ledger = Ledger(
      id: 13,
      contactId: 3,
      currency: 'USD',
      status: 'archived',
      openedAt: DateTime(2025, 4, 1),
      closedAt: DateTime(2026, 2, 2),
    );
    final back = Ledger.fromJson(ledger.toJson());
    expect(back, ledger);
    expect(back.isActive, isFalse);
    expect(back.closedAt, DateTime(2026, 2, 2));
  });

  test('CurrencySummary round-trips every total', () {
    const summary = CurrencySummary(
      currency: 'EUR',
      lendMinor: 1000,
      borrowMinor: 250,
      receiptMinor: 400,
      expenseMinor: 125,
      repaymentReceivedMinor: 300,
      repaymentMadeMinor: 50,
      netMinor: 775,
      heldMinor: 900,
      direction: 'owed_to_user',
    );
    expect(CurrencySummary.fromJson(summary.toJson()), summary);
  });

  test('Category round-trips', () {
    const category = Category(id: 4, name: 'salary');
    expect(Category.fromJson(category.toJson()), category);
  });
}
