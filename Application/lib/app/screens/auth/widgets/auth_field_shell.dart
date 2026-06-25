import 'package:flutter/material.dart';

import '../../../design/app_colors.dart';

/// Pill-shaped auth input container with active green focus border.
class AuthFieldShell extends StatefulWidget {
  const AuthFieldShell({
    super.key,
    required this.hasError,
    required this.builder,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  });

  final bool hasError;
  final Widget Function(FocusNode focusNode) builder;
  final EdgeInsetsGeometry padding;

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
      return Border.all(color: AppColors.error, width: 1);
    }
    if (_focusNode.hasFocus) {
      return Border.all(color: AppColors.primary, width: 1.5);
    }
    return Border.all(color: AppColors.border, width: 1);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: _resolveBorder(),
      ),
      padding: widget.padding,
      child: widget.builder(_focusNode),
    );
  }
}
