import 'package:flutter/material.dart';

class ErrorDialog extends StatelessWidget {
  final String message;
  const ErrorDialog({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    String friendly(String raw) {
      if (raw.contains('Network') || raw.contains('connect')) {
        return 'Unable to connect to the machine right now. Please check your internet connection or try again later.';
      }
      if (raw.toLowerCase().contains('bin')) {
        return 'Trash bin is almost full. Please empty it soon.';
      }
      return raw;
    }

    return AlertDialog(
      title: const Text('Notice'),
      content: Text(friendly(message)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
