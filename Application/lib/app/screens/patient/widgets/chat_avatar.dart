import 'package:flutter/material.dart';

import 'doctor_avatar.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    super.key,
    required this.initials,
    this.name,
    this.imageUrl,
    this.size = 48,
    this.showOnline = true,
  });

  final String initials;
  final String? name;
  final String? imageUrl;
  final double size;
  final bool showOnline;

  @override
  Widget build(BuildContext context) {
    return DoctorAvatar(
      name: name ?? initials,
      imageUrl: imageUrl,
      size: size,
      showOnline: showOnline,
    );
  }
}

String chatInitialsFromName(String name) => doctorInitialsFromName(name);
