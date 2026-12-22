import 'package:flutter/material.dart';

import '../services/config_store.dart';
import 'glass.dart';
import 'strings.dart';
import 'tokens.dart';
import 'widgets.dart';

class CorruptScreen extends StatelessWidget {
  const CorruptScreen({super.key, required this.error, required this.onReset});

  final ConfigCorruptException error;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Tk.contentMaxWidth),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Tk.space3),
              child: StatusPanel(
                color: Tk.danger,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(S.corruptTitle, style: Tk.title),
                    const SizedBox(height: Tk.space2),
                    SelectableText(error.path, style: Tk.mono),
                    const SizedBox(height: Tk.space2),
                    SelectableText(error.reason, style: Tk.bodySecondary),
                    const SizedBox(height: Tk.space3),
                    const Text(S.corruptHint, style: Tk.bodySecondary),
                    const SizedBox(height: Tk.space3),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: AppButton(label: S.corruptReset, kind: ButtonKind.primary, onPressed: onReset),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
