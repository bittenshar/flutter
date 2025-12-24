// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class MessageNotificationListener extends StatefulWidget {
  final Widget child;

  const MessageNotificationListener({
    super.key,
    required this.child,
  });

  @override
  State<MessageNotificationListener> createState() =>
      _MessageNotificationListenerState();
}

class _MessageNotificationListenerState
    extends State<MessageNotificationListener> {
  @override
  Widget build(BuildContext context) {
    // Message notification handling is managed by FirebaseMsg
    // No additional listener needed at widget level
    return widget.child;
  }
}
