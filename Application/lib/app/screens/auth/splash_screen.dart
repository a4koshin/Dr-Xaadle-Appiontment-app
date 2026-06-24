import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../design/app_colors.dart';
import '../../design/app_text_styles.dart';
import '../../models/enums/user_role.dart';
import '../../state/auth_provider.dart';
import '../../state/splash_provider.dart';
import '../../../router/app_router.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _iconAsset = 'assets/icon/iconSquare.png';
  static const _tagline = 'INTERNAL MEDICINE';

  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  SplashProvider? _splashProvider;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _controller.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _splashProvider = context.read<SplashProvider>();
      _splashProvider!.addListener(_onSplashStateChanged);
      _splashProvider!.startSplash();
    });
  }

  Future<void> _onSplashStateChanged() async {
    final provider = _splashProvider;
    if (provider == null) {
      return;
    }

    if (provider.isLoading || provider.destination == null) {
      return;
    }

    if (!mounted) {
      return;
    }

    provider.removeListener(_onSplashStateChanged);

    final destination = provider.destination!;

    if (destination == SplashDestination.patientHome ||
        destination == SplashDestination.doctorHome) {
      final authProvider = context.read<AuthProvider>();
      final loaded = await authProvider.loadCurrentUser();

      if (!mounted) {
        return;
      }

      if (!loaded) {
        AppRouter.goLogin(context);
        return;
      }

      final role = authProvider.userRole;
      if (role != null) {
        AppRouter.goHomeForRole(context, role);
        return;
      }
    }

    _openNextScreen(destination);
  }

  void _openNextScreen(SplashDestination destination) {
    if (destination == SplashDestination.login) {
      AppRouter.goLogin(context);
      return;
    }

    if (destination == SplashDestination.doctorHome) {
      AppRouter.goHomeForRole(context, UserRole.doctor);
      return;
    }

    if (destination == SplashDestination.patientHome) {
      AppRouter.goHomeForRole(context, UserRole.patient);
      return;
    }

    AppRouter.goLogin(context);
  }

  @override
  void dispose() {
    _splashProvider?.removeListener(_onSplashStateChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondary,
      body: SafeArea(
        child: SizedBox(
          width: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 148,
                      height: 148,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(32),
                      ),
                      child: Image.asset(
                        _iconAsset,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.heading1.copyWith(
                        color: AppColors.textOnSecondary,
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _tagline,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.overline.copyWith(
                        color: AppColors.textOnSecondary.withValues(alpha: 0.85),
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.textOnSecondary,
                ),
              ),
              const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}
