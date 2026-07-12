# Hesabat v3 — Two-Ledger Accounting Spec, Repayment Types, Categories & Unified Dashboards

## Context

This plan implements the **formal accounting specification** (two independent ledgers: Cash Balance + per-person Debt Ledger, six transaction types, derived balances, and a worked example any implementation must reproduce). It resolves the long-running "give/receive ≠ debt" confusion and **supersedes parts of the current implementation**:

- Today receipt/expense linked to a person act as debt settlements (`signOf`: expense +1, receipt −1) — the spec says **receipt/expense NEVER touch debt**; settlements become explicit types `REPAYMENT_RECEIVED` / `REPAYMENT_MADE`.
- Today lend/borrow affect cash only when `affects_cash` is set — the spec says **lend/borrow ALWAYS move cash** (lend: cash−, receivable+; borrow: cash+, payable+). The `affects_cash` column and both form toggles ("count from my balance", "settle a person's debt") become obsolete.
- New derived figure: **Net Worth = cash + owed-to-me − I-owe** (only receipt/expense change it — the spec's worked example freezes net worth through all four debt steps).

Bundled UI requests: **dynamic categories** (managed in Settings: salary, gift, …) with **filtering** in the feed and account views; the **account header dashboard** is too low/hidden — make it a compact rings row at the top showing **Received / Gave / Balance** for that person; **Home + All-transactions + account dashboards unified** in the same rings style (add a Net-worth ring).

### The authoritative model (from the spec)

| Type | Cash | Debt (per person) | Net worth | Person |
|---|---|---|---|---|
| RECEIPT | + | none | + | optional (informational tag) |
| EXPENSE | − | none | − | optional (informational tag) |
| LEND | − | receivable + | 0 | **required** |
| BORROW | + | payable + | 0 | **required** |
| REPAYMENT_RECEIVED | + | receivable − | 0 | **required** |
| REPAYMENT_MADE | − | payable − | 0 | **required** |

- Balances are **derived from transaction history** (already true — `balance_service.ts` sums SQL; nothing stored).
- Per-person position is **netted** (one signed number), per the spec's own recommendation: `net = Σ(lend) − Σ(repayment_received) − Σ(borrow) + Σ(repayment_made)`; positive ⇒ they owe the user. Debt sign map: **lend +1, repayment_made +1, borrow −1, repayment_received −1, receipt/expense 0.**
- Cash sign map (all rows, no flag): **receipt/borrow/repayment_received +1; expense/lend/repayment_made −1.**
- Validation: amount > 0 (exists); person required for the 4 debt types; **repayment must not exceed the open debt** (repayment_received ≤ positive net; repayment_made ≤ |negative net|) → 422 `repayment_exceeds_debt`; optional client-side *warning* (not block) when a cash-out entry would make cash negative.

### Worked example (sanity test — any implementation producing different numbers is wrong)

| Step | Transaction | Cash | Ali owes me | I owe Sara | Net Worth |
|------|-------------|------|-------------|------------|-----------|
| 1 | RECEIPT 5000 (salary) | 5000 | 0 | 0 | 5000 |
| 2 | EXPENSE 1000 (rent) | 4000 | 0 | 0 | 4000 |
| 3 | LEND 1500 to Ali | 2500 | 1500 | 0 | 4000 |
| 4 | BORROW 2000 from Sara | 4500 | 1500 | 2000 | 4000 |
| 5 | REPAYMENT_RECEIVED 500 from Ali | 5000 | 1000 | 2000 | 4000 |
| 6 | REPAYMENT_MADE 2000 to Sara | 3000 | 1000 | 0 | 4000 |
| 7 | EXPENSE 300 (food) | 2700 | 1000 | 0 | 3700 |

---

## Data migration (one migration, dialect-branched like `1758943358600`)

DB is **MySQL** in dev (`DB_CONNECTION=mysql`); regenerate `database/schema.ts` via `node ace migration:run` afterward.

1. `ALTER TABLE transactions MODIFY type ENUM('lend','borrow','receipt','expense','repayment_received','repayment_made') NOT NULL`.
2. Convert legacy settlement rows (interpretation A): `UPDATE transactions SET type='repayment_received' WHERE type='receipt' AND ledger_id IS NOT NULL`; same `expense` → `'repayment_made'`. Personal rows keep their types.
3. `DROP COLUMN affects_cash` (cash is now type-derived; note: legacy lend/borrow rows recorded "debt-only" will start counting toward cash — accepted, pre-release data).
4. Second migration: **categories** table (`id`, `user_id` FK CASCADE, `name` varchar(64), timestamps, `UNIQUE(user_id, name)`) and `transactions.category_id` (nullable, FK → categories, `ON DELETE SET NULL`).

---

## Backend — `c:\xampp\htdocs\projects\mine\hisabat\hesabat`

### B1 — Migrations + models
- The two migrations above; run + regenerate `schema.ts` (gains `CategorySchema`, `categoryId`, 6-value type; loses `affectsCash`).
- **Create** `app/models/category.ts` (extends generated `CategorySchema`, `belongsTo User`).
- **Modify** `app/models/user.ts` — add `@hasMany(() => Category)`.
- **Modify** `app/models/transaction.ts` — add `@belongsTo(() => Category)`.

### B2 — Balance service (`app/services/balance_service.ts`)
- `TransactionType` union → 6 values.
- `signOf()` + `SIGNED_MINOR` → debt sign map above (CASE with `ELSE 0` so receipt/expense drop out of debt sums). Used by `outstandingByContact`, `ledgerBalanceByCurrency`, `contactSummary` net.
- `CASH_SIGNED_MINOR` → 6-type cash map; `cashBalance()` drops the `affects_cash` filter (sums all rows).
- `dashboardOverview()` — add `netWorth` per currency = cash + toReceive − toPay (compute from the three maps; include currencies present in any).
- `contactSummary`/`reduceSummary` — totals keyed by all 6 types (`totals: {lend, borrow, receipt, expense, repaymentReceived, repaymentMade}`), `netMinor` uses new `signOf`.

### B3 — Categories API
- **Create** `app/validators/api/category.ts` (`name` 1..64 trimmed) and `app/controllers/api/v1/categories_controller.ts`: `index` (user's categories, ordered), `store` (409 `category_exists` on duplicate), `destroy`. Routes in `start/routes.ts` (authed group): `GET/POST /categories`, `DELETE /categories/:id`.

### B4 — Transactions controller/validators
- Validators: `type` enums → 6 values; add `categoryId: vine.number().positive().nullable().optional()` to create/general/update.
- `store` (ledger context) + `storeGeneral`: person requirement moves to the 4 debt types (`contact_required` 422 for any debt type without a contact/ledger); receipt/expense keep optional link (informational). Remove `affectsCash`/settle handling. Validate `categoryId` belongs to the user (404 otherwise).
- **Repayment guard**: for `repayment_received`/`repayment_made`, fetch `ledgerBalanceByCurrency(user.id, ledgerId)` for the tx currency; reject 422 `repayment_exceeds_debt` if amount > open receivable (positive net) / open payable (|negative net|) respectively. Re-run the same guard in `update` when type/amount changes on a debt row (recompute net excluding the edited row).
- `update`: allow `categoryId` (null clears). `feed` + `index`: `.preload('category')`, emit `categoryName`.

---

## Frontend — `c:\xampp\htdocs\projects\mine\hisabat\hesabat_app`

### F1 — Types & data layer
- `TxType` → 6 values (`repaymentReceived` ↔ api `repayment_received`, etc. via explicit `apiValue`/`fromString`). Getters: `debtSign` (spec map; replaces `sign` semantics), `cashSign`, `isDebtType`. `Transaction.signedMinor` = debt contribution (0 for receipt/expense).
- `Transaction` entity/model: add `categoryId`/`categoryName`; **remove `affectsCash`**; update cache `toJson/fromJson` + `transaction_model.dart` (API). Hydrated cache stays back-compatible (defensive parsing; stale cached states simply refresh).
- Datasource/repo/`SaveTransactionParams`: drop `affectsCash`/`settleDebt` params, add `categoryId`; `createGeneral` keeps optional `contactId`.

### F2 — Categories feature (mirror `features/summary/` clean-arch)
- **Create** `lib/features/categories/`: entity `Category{id,name}`, model, datasource (`GET/POST/DELETE Endpoints.categories`), repo, usecases (get/create/delete), `CategoriesCubit` (list/add/remove), `injections/categories_injection.dart`; register in `inject_singletons.dart`/`inject_factories.dart`; add `Endpoints.categories`.
- **Settings** (`settings_page.dart`): new "Categories" section — list with delete icons + "Add category" dialog (pattern: existing `_SectionHeader` + `ListTile`s).

### F3 — Transaction form (`transaction_form_page.dart`) — big simplification
- Type chips: 6 (with per-type explanatory note cards — 6 texts incl. "He pays you back — reduces what he owes you" / "You pay back — reduces what you owe").
- **Remove** the "count from my balance" and "settle a person's debt" switches entirely. Debt types force the person link (locked on, required); receipt/expense keep the optional "Link to a contact" switch (informational tag).
- Add optional **category picker** (bottom sheet from `GetCategoriesUseCase`, "None" option). Currency picker unchanged (hidden when ledger preset).
- Soft **negative-cash warning**: on submit of expense/lend/repayment_made, if amount > current cash for that currency (from `DashboardCubit`'s cached overview when available) show a confirm dialog — warn, never block.
- Preset-ledger (account) context: all 6 types available, person fixed.

### F4 — Account (contact detail) — header + semantics + filters
- **Replace** the tall donut `_Header` card (`LendBorrowChart`) with a compact rings row at the very top (fixes "dashboard too below / hidden"): 3 × `StatCircle` — **Received** (Σ borrow+repayment_received+receipt with him), **Gave** (Σ lend+repayment_made+expense), **Balance** (netMinor, colored owes-you/you-owe). Data: extend `CurrencySummary` entity/model with the two repayment totals; compute received/gave client-side. Delete `lend_borrow_chart.dart`.
- `LedgerTable`: amount sign/color by **`cashSign`** (money to me + green, from me − red); running Balance column moves **only on debt rows** (`signedMinor` already 0 for receipt/expense); footer → **Received / Gave / Balance**.
- Filter chips row above the table (All / each type / categories present in rows) — single-select, client-side filter (note: running balance recomputes over the filtered view).

### F5 — Dashboards unified (Home + All-transactions)
- `Overview` entity/model + `OverviewCard`: add **Net worth** figure → 4 rings per currency card (My money · Owed to me · I owe · Net worth), same `OverviewPager` on both screens (they already share it — parity kept; bump pager height for 4 rings if wrapping, or use a 2×2 grid inside the card).
- Feed (`all_transactions_page.dart`): row sign via `cashSign`; subtitle gains category name; add a **category filter** chips row next to the currency one (filters compose).

### F6 — Localization (EN + AR)
New keys: `repayment_received` "Repayment received"/"استلام سداد", `repayment_made` "Repayment made"/"تسديد دين", 6 note-card texts, `net_worth` "Net worth"/"صافي الثروة", `received` "Received"/"استلمت", `gave` "Gave"/"أعطيت", `categories`/`category`/`add_category`/`category_name`/`no_categories`/`none`, `category_exists`, `repayment_exceeds_debt` "More than the open debt."/"أكبر من الدين المستحق.", `cash_negative_warn`. Remove/retire `count_from_balance*`, `settle_debt*` keys.

---

## Reuse
- Rings: `StatCircle`/`OverviewCard`/`OverviewPager` (`lib/features/dashboard/presentation/widgets/`).
- Ledger auto-create + single-currency coercion already in `TransactionsController.storeGeneral`/`store` (keep).
- Bottom-sheet pickers: person/currency pickers in `transaction_form_page.dart` — same pattern for category.
- Hydrated caching + `CacheScope` user-stamping — categories cubit can stay plain (small, fetched on demand).
- `ledgerBalanceByCurrency()` for the repayment guard.

## Risks & gotchas
1. **MySQL enum ALTER order**: widen enum first, then convert rows — receipt/expense remain valid values, so no second ALTER needed.
2. **Legacy `affects_cash=false` lend/borrow rows** start counting toward cash after the drop — accepted (pre-release); call out in commit message.
3. **Cached hydrated states** (feed/dashboard/contacts) predate the new fields — `fromJson` must tolerate missing keys; stale figures self-heal on first refresh.
4. `TxType.fromString` default for unknown strings: use `receipt` (harmless — no debt effect); debt-required paths always carry explicit types.
5. Repayment guard vs **multi-currency contact history**: net is per currency — guard against the balance in the tx currency only.
6. `reduceSummary` `totals[type] = total` stays valid (one row per type/currency) — keep single grouping.
7. `LendBorrowChart` deletion must remove its import in `contact_detail_page.dart`; `fl_chart` dep becomes unused (leave in pubspec, harmless).

## Verification
**Backend** (`hesabat/`): `node ace migration:run` → `schema.ts` shows 6-type union, `categoryId`, no `affectsCash`; `npx tsc --noEmit` clean. Then **replay the spec's worked example** via curl (register → the 7 steps) and assert after each step: `GET /summary` overview matches the table exactly (cash 5000→4000→2500→4500→5000→3000→2700; owed-to-me 0→…→1500→1000; I-owe 0→2000→0; **net worth 5000/4000/4000/4000/4000/4000/3700**). Plus: repayment_received 1500 from Ali when he owes 1000 → 422 `repayment_exceeds_debt`; lend without contact → 422; category CRUD + duplicate → 409; feed rows carry `categoryName`.

**Flutter**: `flutter analyze` clean; `flutter test` (update cache round-trip test for new fields). Manual flows: add category in Settings → appears in form picker and as filter chip in feed + account; account header shows compact Received/Gave/Balance rings at top; receipt linked to a person shows in his history with **+ green** and does **not** move his balance; repayment types move balance; dashboards (Home, All-transactions) show identical 4-ring multi-currency cards.
