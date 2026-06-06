import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../controllers/chatController.dart';
import '../controllers/authController.dart';
import '../app/theme/appColors.dart';
import '../app/theme/appIcons.dart';

class CallChatPanel extends StatefulWidget {
  const CallChatPanel({super.key});

  @override
  State<CallChatPanel> createState() => _CallChatPanelState();
}

class _CallChatPanelState extends State<CallChatPanel> {
  final ChatController _chatController = Get.find<ChatController>();
  final AuthController _authController = Get.find<AuthController>();
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!_chatController.isPanelOpen.value) {
        return const SizedBox.shrink();
      }

      final myId = _authController.user.value?.id;

      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Container(
          height: MediaQuery.of(context).size.height * 0.42,
          decoration: BoxDecoration(
            color: AppColors.dark.withOpacity(0.95),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: AppColors.white.withOpacity(0.1)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                child: Row(
                  children: [
                    Text(
                      'Chat',
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _chatController.togglePanel,
                      icon: const Icon(
                        AppIcons.chevronDown,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Obx(() {
                  if (_chatController.messages.isEmpty) {
                    return Center(
                      child: Text(
                        'Send a message during the call',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.white.withOpacity(0.5),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    reverse: true,
                    itemCount: _chatController.messages.length,
                    itemBuilder: (_, index) {
                      final msg = _chatController
                          .messages[_chatController.messages.length - 1 - index];
                      final isMine = msg['senderId'] == myId;
                      final ts = msg['timestamp'] != null
                          ? DateTime.tryParse(msg['timestamp'].toString())
                          : null;

                      return Align(
                        alignment: isMine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.75,
                          ),
                          decoration: BoxDecoration(
                            color: isMine
                                ? AppColors.primary
                                : AppColors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['message']?.toString() ?? '',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  color: AppColors.white,
                                ),
                              ),
                              if (ts != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('hh:mm a').format(ts),
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    color: AppColors.white.withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  12 + MediaQuery.of(context).padding.bottom,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        style: GoogleFonts.inter(color: AppColors.white),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle: GoogleFonts.inter(
                            color: AppColors.white.withOpacity(0.4),
                          ),
                          filled: true,
                          fillColor: AppColors.white.withOpacity(0.1),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: _send,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _send(_textController.text),
                      icon: const Icon(
                        AppIcons.send,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _send(String text) {
    _chatController.sendMessage(text);
    _textController.clear();
  }
}
