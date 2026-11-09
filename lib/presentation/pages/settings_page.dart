import 'package:flutter/material.dart';
import '../widgets/settings/about_card.dart';
import '../widgets/settings/account_card.dart';
import '../widgets/settings/feedback_card.dart';
import '../widgets/settings/sync_card.dart';

/// Ajustes: sincronización, feedback de escaneo, cuenta y acerca de.
///
/// Cada tarjeta lee su propio provider del contexto; la página solo compone.
class SettingsPage extends StatelessWidget {
  /// Key de la sección SINCRONIZACIÓN para que el home pueda desplazarse
  /// hasta ella después de un login correcto.
  final GlobalKey? syncKey;

  const SettingsPage({super.key, this.syncKey});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Column(
              key: syncKey,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSectionTitle('SINCRONIZACIÓN', colorScheme),
                const SizedBox(height: 8),
                const SyncCard(),
              ],
            ),
            const SizedBox(height: 24),
            _buildSectionTitle('AL ESCANEAR', colorScheme),
            const SizedBox(height: 8),
            const FeedbackCard(),
            const SizedBox(height: 24),
            _buildSectionTitle('CUENTA', colorScheme),
            const SizedBox(height: 8),
            const AccountCard(),
            const SizedBox(height: 24),
            _buildSectionTitle('ACERCA DE', colorScheme),
            const SizedBox(height: 8),
            const AboutCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface.withValues(alpha: 0.7),
        ),
      ),
    );
  }
}
