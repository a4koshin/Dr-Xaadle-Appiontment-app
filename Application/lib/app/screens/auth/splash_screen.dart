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
import 'package:flutter_screenutil/flutter_screenutil.dart';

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
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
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
      // Splash already validated /auth/me; hydrate AuthProvider (or clear if stale).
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

      AppRouter.goLogin(context);
      return;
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
      backgroundColor: AppColors.background,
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
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22.r),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.secondary.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22.r),
                        child: Image.asset(
                          _iconAsset,
                          width: 88.w,
                          height: 88.h,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Text(
                      AppConfig.appName,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.heading2.copyWith(
                        color: AppColors.secondary,
                        fontSize: 28.sp,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      _tagline,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.secondary,
                        fontSize: 11.sp,
                        letterSpacing: 2.4,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 22.w,
                height: 22.h,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppColors.secondary,
                ),
              ),
              SizedBox(height: 48.h),
            ],
          ),
        ),
      ),
    );
  }
}
