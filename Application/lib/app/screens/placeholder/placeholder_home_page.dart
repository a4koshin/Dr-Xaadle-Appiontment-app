import 'package:flutter/material.dart';

import '../../config/app_config.dart';

/// Temporary screen until login and home shells are built.
class PlaceholderHomePage extends StatelessWidget {
  const PlaceholderHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(AppConfig.appName),
      ),
    );
  }
}
