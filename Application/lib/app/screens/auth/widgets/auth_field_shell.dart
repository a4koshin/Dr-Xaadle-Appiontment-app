import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../design/app_colors.dart';
import '../../../design/app_responsive.dart';

/// Pill-shaped auth input container with active green focus border.
class AuthFieldShell extends StatefulWidget {
  const AuthFieldShell({
    super.key,
    required this.hasError,
    required this.builder,
    this.padding,
  });

  final bool hasError;
  final Widget Function(FocusNode focusNode) builder;
  final EdgeInsetsGeometry? padding;

  @override
  State<AuthFieldShell> createState() => _AuthFieldShellState();
}

class _AuthFieldShellState extends State<AuthFieldShell> {
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    setState(() {});
  }

  Border? _resolveBorder() {
    if (widget.hasError) {
      return Border.all(color: AppColors.error, width: 1.w);
    }
    if (_focusNode.hasFocus) {
      return Border.all(color: AppColors.primary, width: 1.5);
    }
    return Border.all(color: AppColors.border, width: 1.w);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppResponsive.controlHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10.r),
        border: _resolveBorder(),
      ),
      padding: widget.padding ?? EdgeInsets.symmetric(horizontal: 14.w),
      child: widget.builder(_focusNode),
    );
  }
}
