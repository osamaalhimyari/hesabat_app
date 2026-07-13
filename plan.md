# Feature Plan: Money Held With a Contact (Trust / أمانة)

## Why

Sometimes I have money but I keep it with someone else; later I take it back from him, or tell him to give some of it to whomever I want. The app must track this as **my money with him** — separate from debts (he doesn't *owe* me; he *holds* for me) and separate from my wallet.

**Decisions:**
- One direction only: my money with others (no "he keeps his money with me").
- "Tell him to pay a third party" = plain spending (my held money decreases, wallet untouched, net worth decreases). The receiver is noted via note/category only — never tracked as owing me.
- Shown everywhere: dashboard donut + net worth, account header, contact list tile.
- **Net worth = cash + owed-to-me − I-owe + held.**

## Model: 3 new transaction types (no flag columns — everything derives from `type`)

| type | cash | debt | hold (new) | meaning |
|---|---|---|---|---|
| `hold_deposit` | −1 | 0 | +1 | I put my money with him |
| `hold_withdraw` | +1 | 0 | −1 | I take my money back |
| `hold_spend` | 0 | 0 | −1 | he pays it out for me (money consumed) |

All three require a contact and live on the contact's per-currency ledger. Existing 6 types get hold sign 0. Display sign for rows: `flowSign = cashSign != 0 ? cashSign : holdSign` (so `hold_spend` renders as an outflow).

**Guard:** `hold_withdraw`/`hold_spend` may not exceed the ledger's current held balance → 422 `insufficient_held` (mirrors `repayment_exceeds_debt`, including the update-path re-check excluding the edited row). Archiving a ledger with held ≠ 0 → 409 `held_outstanding` (physical money must be taken back or spent first).

## Backend (hesabat/)
1. Migration `1758943359100_add_hold_transaction_types`: widen the `transactions.type` enum to 9 values (down(): relabel deposit/spend→expense, withdraw→receipt, then narrow — lossy, documented).
2. `balance_service.ts`: `holdSignOf()`, `HOLD_SIGNED_MINOR` CASE; `CASH_SIGNED_MINOR` gains hold_withdraw (+) / hold_deposit (−), hold_spend → 0; `heldByContact()`, `ledgerHeldByCurrency()`; `CurrencySummary.heldMinor` + hold totals; `DashboardOverview.held` + netWorth includes held.
3. `transaction.ts` validator: 3 new enum values.
4. `transactions_controller.ts`: `CONTACT_REQUIRED_TYPES` = debt ∪ hold; `insufficient_held` guard in store/storeGeneral/update; update also blocks re-typing a personal (ledgerless) row to a contact-required type.
5. `contacts_controller.ts`: attach `held` per contact (index/show) alongside `outstanding`.
6. `summary_controller.ts`: global overview emits `held`; contact summary emits `held {minor, display}`.
7. `ledgers_controller.ts` archive: 409 `held_outstanding` when held ≠ 0.

## Frontend (hesabat_app/)
1. `TxType`: `holdDeposit/holdWithdraw/holdSpend` + `holdSign`/`isHoldType`/`flowSign`; labels/notes; colors in `tx_type_visuals.dart` (deposit=tertiary, withdraw=info, spend=warning).
2. `ledger_table.dart` + feed `_FeedRow`: amount sign/footer partition by `flowSign` (not `cashSign`).
3. **Form**: kind row of 3 chips — *Only my wallet* / *Debt* / *Kept with him* — plus adaptive direction: wallet/debt → Give/Take; kept → *Keep with him* / *Take back* / *He paid out for me*. Info note card per derived type stays. Person required for Debt & Kept in the general flow; personal edits can't switch to Debt/Kept.
4. Dashboard: `Overview.held` + "With others" donut ring row; netWorth fallback includes held; old cached JSON without `held` stays valid.
5. Contacts: `Contact.held` + tile "with him: X" line (also when debt is Settled).
6. Account header: `CurrencySummary.heldMinor` (+ in `isEmpty`) + emphasized "My money with him" row in the header donut.
7. Localization EN/AR: type labels/notes, kind/direction labels, `held_with_him`, `with_others`, `insufficient_held`, `held_outstanding`.
8. Cache round-trip tests for Transaction/Overview/Contact with held + stale-cache tolerance.

## Verification
- Backend: `npx tsc --noEmit`; `node ace migration:run`; live replay: deposit 100 → held 100, cash −100, net worth unchanged; withdraw 30 → held 70; spend 20 → held 50, net worth −20; over-withdraw → 422; hold without contact → 422; archive with held → 409; `GET /contacts` carries `held`.
- Frontend: `flutter analyze` = 0, `flutter test` all pass; manual form/dashboard/tile/header checks.

## Accepted v1 risks
- Migration down() lossy once hold rows exist.
- Old app builds render hold rows as "Receipt" (fromString fallback) — server math unaffected.
- Editing away a deposit under existing withdraws can drive held negative (parity with the existing repayment edit hole).
- Ledger Received/Gave footer mixes wallet + custody flows (deposit counts as "gave").
