import 'package:flutter/material.dart';

import '/core/constants/app_constants.dart';
import '/core/extensions/context_extensions.dart';

/// Shown while [AuthCubit.bootstrap] resolves the stored token. The router
/// redirect moves away as soon as the auth status settles.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.account_balance_wallet_rounded, size: 64, color: context.colors.primary),
            const SizedBox(height: 16),
            Text(AppConstants.appName, style: context.text.headlineMedium),
            const SizedBox(height: 28),
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}
