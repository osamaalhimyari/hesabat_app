# Hesabat — Cash Wallet, Dashboard & Global Feed

## Context

Hesabat today is a **per-contact debt ledger**. All four transaction types (`lend`/`borrow`/`receipt`/`expense`) only ever move one contact's debt balance — `expense` behaves exactly like `lend` (+1), `receipt` like `borrow` (−1). There is **no personal cash balance, no contact-less expenses, no dashboard, and the global `/summary` endpoint exists but the app never calls it**. The Save button on the transaction form sits inline at the bottom of a scrolling list, so it slides away behind the keyboard.

This change adds the "missing pieces" and **resolves the app's #1 open design decision** (the meaning of `receipt`/`expense`). Confirmed model:

| Decision | Answer |
|---|---|
| "My money" number | **Cash wallet** = Σ personal receipts − Σ personal expenses (debts tracked separately, not mixed in) |
| Contact-less entry | **No person ⇒ it's mine** (a personal cash entry) |
| receipt/expense vs debt | **Optional toggle**: toggling "settle a person's debt" turns the entry into a debt-settlement (moves that person's balance, *not* the cash wallet). Off ⇒ personal cash entry |
| Dashboard "commitments" | Colored **circle widgets** (number in the middle): current balance, to-receive (debts owed to me), to-pay (debts I owe) |

**Core rule that makes it coherent:** a transaction affects **either** the cash wallet **or** a person's debt, never both. `lend`/`borrow` are always debt entries (unchanged). `receipt`/`expense` are cash entries **unless** linked to a person (then they're debt settlements, "not an expense").

**Intended outcome:** Home shows a dashboard of colored balance circles above the accounts list; tapping it opens a global feed of every transaction. Users can log personal expenses (electricity, food…) with no contact. Entering a single account still shows only its transactions. The Save button stays pinned above the keyboard.

---

## Model reference (the one rule to keep straight)

```
CASH WALLET (per currency)  = Σ(receipt where ledger_id IS NULL) − Σ(expense where ledger_id IS NULL)
DEBT BALANCE (per contact)  = existing signOf math, over rows WHERE ledger_id IS NOT NULL
                              lend +1, expense +1, borrow −1, receipt −1   (unchanged)
```
⚠️ **The cash sign is inverted vs. the debt sign.** Cash: receipt **+**, expense **−**. Debt: receipt **−**, expense **+**. `cashBalance()` must use its own SQL `CASE`, NOT the existing `SIGNED_MINOR`.

Personal entry ⇔ `ledger_id IS NULL`. Debt entry ⇔ `ledger_id` set. That single nullable column encodes everything; the debt queries already inner-join `ledgers`, so personal rows drop out for free.

---

## Backend — `c:\xampp\htdocs\projects\mine\hisabat\hesabat`

### Phase B1 — Migration: nullable `ledger_id`
**Create** `database/migrations/<ts>_make_transactions_ledger_id_nullable.ts`
- `up()`: make `transactions.ledger_id` nullable, **keeping** the FK + `ON DELETE CASCADE`. Branch by dialect (mirror the deferred-raw pattern in `1758943358400_create_ledgers_table.ts`):
  - MySQL: `ALTER TABLE transactions MODIFY ledger_id INT UNSIGNED NULL` (type unchanged ⇒ FK survives).
  - SQLite (dev default): `table.integer('ledger_id').unsigned().nullable().alter()` — verify the rebuilt table keeps the FK.
- `down()`: restore `NOT NULL` — **lossy**; first `DELETE WHERE ledger_id IS NULL` or document that reversal needs an empty personal set.
- Run `node ace migration:run` afterward to **regenerate `database/schema.ts`** so `TransactionSchema.ledgerId` becomes `number | null` (otherwise `storePersonal` setting `ledgerId: null` is a type error). No enum change needed — `receipt`/`expense` already exist.
- ✅ Confirmed safe: the ledgers `active_contact_id` STORED generated column derives from `ledgers.contact_id`, unrelated to `transactions.ledger_id`.

### Phase B2 — Balance service + dashboard summary
**Modify** `app/services/balance_service.ts`
- Add `cashBalance(userId)` → per-currency, `WHERE tx.user_id=? AND tx.ledger_id IS NULL`, using `SUM(tx.amount_minor * CASE tx.type WHEN 'receipt' THEN 1 WHEN 'expense' THEN -1 ELSE 0 END)`.
- Add `dashboardOverview(userId)` returning three per-currency buckets: `cash` (from `cashBalance`), `toReceive` (Σ positive balances from `outstandingByContact`), `toPay` (Σ |negative balances|).
- Existing debt functions need **no** `IS NOT NULL` filter (inner joins already exclude null-ledger rows — verified lines 40/93/112).

**Modify** `app/controllers/api/v1/summary_controller.ts`
- Rewrite `global()` to return `{ overview: { defaultCurrency, cash:[{currency,minor,display}], toPay:[…], toReceive:[…] } }` (client never used the old shape; `formatMinor` already imported). Leave `contact()` untouched — contact detail depends on it.

### Phase B3 — Personal create + global feed
**Modify** `app/validators/api/transaction.ts` — add `createPersonalTransactionValidator` (`type: vine.enum(['receipt','expense'])` + amount/currency/occurredAt/note, same rules as create).

**Modify** `app/controllers/api/v1/transactions_controller.ts`
- `storePersonal()`: validate personal; `currency = payload.currency?.toUpperCase() || user.defaultCurrency || 'USD'`; `user.related('transactions').create({ ledgerId: null, … })`. Reuse the Luxon date guard (lines 45-48).
- `feed()`: `user.related('transactions').query().preload('ledger', q=>q.preload('contact')).orderBy('occurred_at','desc').orderBy('id','desc').paginate(page, perPage)`. Map each row: attach `contactId = t.ledger?.contactId ?? null`, `contactName = t.ledger?.contact?.name ?? null`, `isPersonal = t.ledgerId == null`, reusing the model's `amount` serializer.

**Modify** `start/routes.ts` (authed `/api/v1` group): add `GET /transactions → feed`, `POST /transactions → storePersonal`. The **settle-debt** path keeps using the existing `POST /ledgers/:ledgerId/transactions`.

---

## Frontend — `c:\xampp\htdocs\projects\mine\hisabat\hesabat_app`

### Phase F1 — Entity / model / datasource
**Modify** `lib/features/transactions/domain/entities/transaction.dart` — `ledgerId` → `int?`; add `int? contactId`, `String? contactName`, `bool get isPersonal => ledgerId == null`; update `props`.

**Modify** `lib/features/transactions/data/models/transaction_model.dart` — **fix the latent crash**: line 24 `(json['ledgerId'] as num).toInt()` → `(json['ledgerId'] as num?)?.toInt()`; parse `contactId`, `contactName`, `isPersonal`.

**Modify** `lib/features/transactions/data/datasources/transactions_remote_datasource.dart` (+ repo/impl/usecases) — add `fetchFeed({int page})` → `GET /transactions`; `createPersonal({type, amount, occurredAt, note})` → `POST /transactions`. Add `get_feed_usecase.dart`; extend `SaveTransactionParams`/`save_transaction_usecase.dart` with `int? ledgerId`, `bool settleDebt`, `int? contactId`.

### Phase F2 — Transaction form (settle toggle + pinned Save)
**Modify** `lib/features/transactions/presentation/pages/transaction_form_page.dart`
- Make `ledgerId` optional; accept optional preset `contactId`/`contactName`.
- Add a `SwitchListTile` **"Settle a person's debt"**, shown only for `receipt`/`expense` **when no ledger is preset**. When ON → reveal a person picker (backed by contacts' `GetContactsUseCase`). In global-add context restrict the type chips to `receipt`/`expense`.
- **Move the Save button into `Scaffold.bottomNavigationBar`**, reusing the `_ImportBar` pattern in `lib/features/contacts/presentation/pages/import_contacts_page.dart` (`SafeArea` + full-width `ElevatedButton`, disabled while submitting). This fixes the keyboard/scroll hiding.
- Submit routing: preset ledger → existing ledger create/update; no ledger + toggle OFF → `createPersonal`; no ledger + toggle ON + person → resolve that contact's current ledger via `GET /contacts/:id/ledgers/current`, then ledger create.
- **Edit mode:** hide the settle toggle — flipping personal↔debt isn't supported by `PATCH /transactions/:id` (it never sets `ledgerId`). Create-time only.

### Phase F3 — Dashboard feature + Home placement
**Create** `lib/features/dashboard/` (mirror `features/summary/` clean-arch): `overview` entity/model, datasource → `GET /summary` (`Endpoints.summary`, already defined), repo, `get_overview_usecase.dart`, `dashboard_cubit.dart` + state, `injections/dashboard_injection.dart`.
- `presentation/widgets/stat_circle.dart` — a colored circle with the number centered. **Simplest:** `Container` + `BoxDecoration(shape: BoxShape.circle)` + centered `Text` (no chart dep); use `fl_chart` ring only if a progress-ring look is wanted (pattern in `lend_borrow_chart.dart`). Colors: balance → `context.semantic.info`; to-receive → `context.semantic.success`; to-pay → `context.colors.error`.

**Modify** `lib/features/contacts/presentation/pages/contacts_page.dart` — put a `_DashboardHeader` (row of 3 `StatCircle`s from `BlocProvider<DashboardCubit>()..load()`) **above** the contacts `ListView`; pull-to-refresh refreshes both. The header is tappable → global feed. Pick the `defaultCurrency` bucket per circle.

### Phase F4 — Global transactions feed page
**Create** `lib/features/transactions/presentation/pages/all_transactions_page.dart` + `presentation/bloc/transactions_feed/transactions_feed_cubit.dart` (+ state).
- Header: overall balance from the dashboard `overview` (**not** a running balance).
- Rows: a **plain list** (date · contact name or "Personal" · type dot · signed amount), reusing `_TypeDot` styling from `ledger_table.dart`. **Do NOT reuse `LedgerTable`'s running-balance column** — it's single-currency and mixes the two opposing sign conventions.
- Tap debt row → contact detail; tap personal row → edit personal entry.

### Phase F5 — Global "add personal entry" entry point
Add a FAB/menu (on the feed page and/or Home dashboard) opening `TransactionFormPage` with **no ledger, no preset contact** → defaults to a personal receipt/expense with the settle toggle available.

### Phase F6 — Wiring
- `lib/core/config/endpoints.dart` — add `static const transactions = '/transactions';`.
- `lib/injections/inject_singletons.dart` + `inject_factories.dart` — register dashboard; `features/transactions/injections/transactions_injection.dart` — register feed usecase + `TransactionsFeedCubit`.
- `lib/routes/routes_names.dart` + `routers.dart` — add `allTransactions` route (+ a global tx-form route). **Gotcha:** the current `transactionForm` route casts `extra['ledgerId'] as num` (non-null) — add a sibling route or make the builder tolerate a null `ledgerId`.
- Localization (`translation_keys.dart` + `lang/en_us.dart` + `lang/ar_ar.dart`), EN / AR:
  `overview` "Overview"/"نظرة عامة" · `my_money` "My money"/"رصيدي" · `to_pay` "To pay"/"عليك" · `to_receive` "To receive"/"لك" · `all_transactions` "All transactions"/"كل المعاملات" · `personal` "Personal"/"شخصي" · `settle_debt` "Settle a person's debt"/"تسوية دين شخص" · `select_person` "Select a person"/"اختر شخصًا" · `overall_balance` "Overall balance"/"الرصيد الإجمالي" · `add_personal` "Add entry"/"إضافة عملية".

---

## Critical files
- `hesabat/app/services/balance_service.ts` — cash vs debt math (inverted sign!)
- `hesabat/app/controllers/api/v1/transactions_controller.ts` — `storePersonal` + `feed`
- `hesabat/app/controllers/api/v1/summary_controller.ts` — dashboard `overview` shape
- `hesabat/database/migrations/<ts>_make_transactions_ledger_id_nullable.ts` (+ regenerate `schema.ts`)
- `hesabat_app/.../transactions/data/models/transaction_model.dart` — null-ledger crash fix
- `hesabat_app/.../transactions/presentation/pages/transaction_form_page.dart` — settle toggle + pinned Save
- `hesabat_app/.../contacts/presentation/pages/contacts_page.dart` — dashboard header

## Reuse (don't reinvent)
- Pinned footer button → `_ImportBar` in `import_contacts_page.dart`.
- Circle/ring chart → `LendBorrowChart` (`lib/features/summary/presentation/widgets/lend_borrow_chart.dart`).
- Money formatting → `MoneyFormatter` (`lib/core/utils/money_formatter.dart`) / backend `formatMinor` (`app/services/money.ts`).
- Ledger auto-creation for settle-debt → `GET /contacts/:id/ledgers/current` (`LedgersController.current`).
- Type-dot styling → `_TypeDot` in `ledger_table.dart`.

## Risks & gotchas
1. **Inverted cash sign** — `cashBalance` must use its own `CASE`, never `SIGNED_MINOR`.
2. **Nullable-FK migration** — MySQL `MODIFY … NULL` keeps the FK; SQLite rebuilds the table — verify FK survives. Prefer dialect-branched raw SQL.
3. **Regenerate `schema.ts`** after the migration or `ledgerId: null` won't type-check.
4. **Flutter non-null casts** — fix `transaction_model.dart:24` and `routers.dart` `extra['ledgerId'] as num`.
5. **No running balance in the global feed** — mixed currencies + opposing sign conventions make it meaningless; show per-currency net in the header.
6. **No personal↔debt flip on edit** — `PATCH /transactions/:id` doesn't set `ledgerId`; hide the toggle in edit mode.
7. **Multi-currency dashboard** — circles show the user's default currency; don't sum across currencies (decide a "more" affordance later).
8. **Down migration is lossy** once personal rows exist.

## Verification (end-to-end)
**Backend** (from `hesabat/`):
- `node ace migration:run` succeeds; `database/schema.ts` shows `ledgerId: number | null`.
- `POST /api/v1/transactions {"type":"expense","amount":"12.50","occurredAt":"2026-07-12"}` → 201; feed shows it with `isPersonal:true`, `contactName:null`.
- Same with `"type":"lend"` → 422.
- `POST /api/v1/ledgers/:id/transactions {receipt}` still moves that contact's balance (unchanged).
- `GET /api/v1/summary` → `overview.cash = Σ personal receipts − expenses`; `toReceive`/`toPay` match Σ positive/negative contact balances on `GET /contacts`.
- Regression: a personal expense does **not** change any contact's outstanding balance.

**Flutter** (`flutter analyze` clean + `flutter test`):
- Home shows 3 stat circles above the contacts list; pull-to-refresh updates both.
- Tap dashboard → global feed with overall-balance header, mixed personal/debt rows newest-first.
- Global add, toggle OFF → saves personal (feed shows "Personal", cash circle moves). Toggle ON + person → saves as that contact's debt entry (contact balance + to-pay/to-receive move; cash unchanged).
- From a contact detail, form presets the ledger, no settle toggle, contact math unchanged.
- Long note field: Save button stays pinned above the keyboard.
