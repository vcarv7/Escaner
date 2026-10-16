import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import 'settings_card.dart';

/// Tarjeta AL ESCANEAR: feedback del escaneo (sonido, vibración o ninguno).
class FeedbackCard extends StatelessWidget {
  const FeedbackCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final settings = context.watch<SettingsProvider>();

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRadioOption(
            key: const ValueKey('settings_feedback_none'),
            label: 'Ninguno',
            isSelected: settings.scanFeedback == ScanFeedback.none,
            onTap: () => settings.setScanFeedback(ScanFeedback.none),
            colorScheme: colorScheme,
          ),
          _buildRadioOption(
            key: const ValueKey('settings_feedback_sound'),
            label: 'Sonido',
            isSelected: settings.scanFeedback == ScanFeedback.sound,
            onTap: () => settings.setScanFeedback(ScanFeedback.sound),
            colorScheme: colorScheme,
          ),
          _buildRadioOption(
            key: const ValueKey('settings_feedback_vibration'),
            label: 'Vibración',
            isSelected: settings.scanFeedback == ScanFeedback.vibration,
            onTap: () => settings.setScanFeedback(ScanFeedback.vibration),
            colorScheme: colorScheme,
          ),
        ],
      ),
    );
  }

  Widget _buildRadioOption({
    Key? key,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme colorScheme,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 26,
              color: isSelected ? colorScheme.primary : colorScheme.outline,
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 17,
                color: isSelected
                    ? colorScheme.onSurface
                    : colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
