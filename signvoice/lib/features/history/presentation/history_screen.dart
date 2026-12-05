import 'package:flutter/material.dart';

import 'package:signvoice/core/widgets/empty_state.dart';

/// History tab. Recognised phrases are saved here once live translation
/// exists (plan 14.8); until then it shows its empty state.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: const SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: EmptyState(
              icon: Icons.history_rounded,
              title: 'No translations yet',
              message:
                  'Each phrase SignVoice recognises is saved here on this '
                  'phone, newest first, so you can play it again. Nothing is '
                  'uploaded.',
            ),
          ),
        ),
      ),
    );
  }
}
