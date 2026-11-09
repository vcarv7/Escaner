import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/settings_theme.dart';
import '../../providers/settings_provider.dart';
import 'feedback_option_chip.dart';
import 'settings_card.dart';

/// Tarjeta AL ESCANEAR: feedback del escaneo (sonido, vibración o ninguno).
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notificación al detectar un código:',
            style: TextStyle(fontSize: 12, color: SettingsTheme.muted),
          ),
          const SizedBox(height: 12),
          Center(
            child: FeedbackOptionChip(
              key: const ValueKey('settings_feedback_none'),
              label: 'Ninguno',
              isSelected: settings.scanFeedback == ScanFeedback.none,
              onTap: () => settings.setScanFeedback(ScanFeedback.none),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FeedbackOptionChip(
                  key: const ValueKey('settings_feedback_sound'),
                  label: 'Sonido',
                  isSelected: settings.scanFeedback == ScanFeedback.sound,
                  onTap: () => settings.setScanFeedback(ScanFeedback.sound),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FeedbackOptionChip(
                  key: const ValueKey('settings_feedback_vibration'),
                  label: 'Vibración',
                  isSelected: settings.scanFeedback == ScanFeedback.vibration,
                  onTap: () => settings.setScanFeedback(ScanFeedback.vibration),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
