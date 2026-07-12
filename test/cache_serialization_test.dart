import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/features/contacts/domain/entities/contact.dart';
import 'package:hesabat_app/features/contacts/domain/entities/currency_balance.dart';
import 'package:hesabat_app/features/dashboard/domain/entities/overview.dart';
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
}
