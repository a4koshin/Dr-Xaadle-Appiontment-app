import 'package:flutter/material.dart';

import 'app/config/app_config.dart';
import 'app/design/app_theme.dart';
import 'app/widgets/call_socket_listener.dart';
import 'router/app_router.dart';

class DrXaadleApp extends StatelessWidget {
  const DrXaadleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      routes: AppRouter.routes,
      onGenerateRoute: AppRouter.onGenerateRoute,
      builder: (context, child) {
        return CallSocketListener(
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
