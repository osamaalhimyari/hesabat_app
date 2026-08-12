import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hesabat_app/core/localization/app_localizations.dart';
import 'package:hesabat_app/core/theme/app_theme.dart';
import 'package:hesabat_app/features/dashboard/domain/entities/overview.dart';
import 'package:hesabat_app/features/dashboard/presentation/widgets/overview_dialog.dart';

/// The dashboard rings are small on Home; tapping them opens this dialog, which
/// shows every currency at a readable size instead of one behind a swipe.
const _overview = Overview(
  defaultCurrency: 'USD',
  cash: [
    CurrencyAmount(currency: 'USD', minor: 40000),
    CurrencyAmount(currency: 'EUR', minor: 2500),
  ],
  toReceive: [CurrencyAmount(currency: 'USD', minor: 10000)],
  toPay: [CurrencyAmount(currency: 'EUR', minor: 500)],
);

/// Pumps a host screen with one button that opens the dialog for [overview],
/// then taps it. Settles first: the localization delegates resolve
/// asynchronously, so the very first frame has no tree to tap.
Future<void> _openDialog(WidgetTester tester, Overview overview) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(false),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => OverviewDialog.show(context, overview),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens from a tap and renders one card per currency', (tester) async {
    await _openDialog(tester, _overview);

    expect(find.byType(OverviewDialog), findsOneWidget);
    // Both currencies are on screen at once — no swiping to reach the second.
    expect(find.text('USD'), findsOneWidget);
    expect(find.text('EUR'), findsOneWidget);
    // And each one's figures came through.
    expect(find.textContaining('400'), findsWidgets);
    expect(find.textContaining('25'), findsWidgets);
  });

  testWidgets('closes on the close button', (tester) async {
    await _openDialog(tester, _overview);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.byType(OverviewDialog), findsNothing);
  });

  testWidgets('falls back to the default currency when nothing is held', (tester) async {
    await _openDialog(tester, const Overview(defaultCurrency: 'IQD'));

    // An empty account still shows its ring rather than a blank dialog.
    expect(find.text('IQD'), findsOneWidget);
  });
}
