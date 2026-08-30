import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'app/config/app_config.dart';
import 'app/design/app_responsive.dart';
import 'app/design/app_theme.dart';
import 'app/state/locale_provider.dart';
import 'app/widgets/call_socket_listener.dart';
import 'l10n/app_localizations.dart';
import 'router/app_router.dart';

/// Flutter's bundled Material/Cupertino translations don't cover Somali yet.
/// Fall back to the English strings for built-in widget chrome (date
/// pickers, default OK/Cancel, etc.) while [AppLocalizations] still serves
/// our own Somali app copy.
class _FallbackMaterialLocalizationsDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      !GlobalMaterialLocalizations.delegate.isSupported(locale);

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      DefaultMaterialLocalizations.load(locale);

  @override
  bool shouldReload(_FallbackMaterialLocalizationsDelegate old) => false;
}

class _FallbackCupertinoLocalizationsDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      !GlobalCupertinoLocalizations.delegate.isSupported(locale);

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      DefaultCupertinoLocalizations.load(locale);

  @override
  bool shouldReload(_FallbackCupertinoLocalizationsDelegate old) => false;
}

class DrXaadleApp extends StatelessWidget {
  const DrXaadleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppResponsive.wrap(
      builder: (context, child) {
        return Consumer<LocaleProvider>(
          builder: (context, localeProvider, _) {
            return MaterialApp(
              title: AppConfig.appName,
              debugShowCheckedModeBanner: false,
              navigatorKey: AppRouter.navigatorKey,
              theme: AppTheme.light,
              locale: localeProvider.locale,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                _FallbackMaterialLocalizationsDelegate(),
                _FallbackCupertinoLocalizationsDelegate(),
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              initialRoute: AppRoutes.splash,
              routes: AppRouter.routes,
              onGenerateRoute: AppRouter.onGenerateRoute,
              builder: (context, child) {
                return CallSocketListener(
                  child: child ?? const SizedBox.shrink(),
                );
              },
            );
          },
        );
      },
    );
  }
}
