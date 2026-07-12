import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

import 'core/constants/app_constants.dart';
import 'core/localization/app_localizations.dart';
import 'core/services/locale_service.dart';
import 'core/services/theme_service.dart';
import 'features/auth/presentation/bloc/auth/auth_cubit.dart';
import 'injections/injection.dart';
import 'logic/localization/locale_cubit.dart';
import 'logic/localization/locale_state.dart';
import 'logic/theme/theme_cubit.dart';
import 'logic/theme/theme_state.dart';
import 'routes/routers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _initHydratedStorage();
  await initDependencies();
  // Resolve the stored token; the router shows the splash until it settles.
  unawaited(sl<AuthCubit>().bootstrap());
  runApp(const App());
}

/// Builds the [HydratedBloc] storage, recovering from a corrupt persisted box.
/// A box left by a previous install/version can fail to open — if we let that
/// throw, `main` dies before `runApp` and the app shows a blank white screen.
/// On failure we wipe the hydrated files and rebuild (falling back to default
/// locale/theme) so the app always starts.
Future<void> _initHydratedStorage() async {
  final path = (await getApplicationDocumentsDirectory()).path;
  final directory = HydratedStorageDirectory(path);
  try {
    HydratedBloc.storage = await HydratedStorage.build(storageDirectory: directory);
  } catch (_) {
    try {
      final dir = Directory(path);
      if (dir.existsSync()) {
        for (final entity in dir.listSync()) {
          if (entity is File &&
              (entity.path.endsWith('.hive') || entity.path.endsWith('.lock'))) {
            try {
              entity.deleteSync();
            } catch (_) {}
          }
        }
      }
    } catch (_) {}
    HydratedBloc.storage = await HydratedStorage.build(storageDirectory: directory);
  }
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>.value(value: sl<LocaleCubit>()),
        BlocProvider<ThemeCubit>.value(value: sl<ThemeCubit>()),
        BlocProvider<AuthCubit>.value(value: sl<AuthCubit>()),
      ],
      child: BlocBuilder<LocaleCubit, LocaleState>(
        builder: (context, localeState) {
          return BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, _) {
              final themeService = sl<ThemeService>();
              return MaterialApp.router(
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                themeMode: themeService.themeMode,
                theme: themeService.lightTheme,
                darkTheme: themeService.darkTheme,
                locale: localeState.locale,
                supportedLocales: sl<LocaleService>().supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                routerConfig: router,
              );
            },
          );
        },
      ),
    );
  }
}
