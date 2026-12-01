import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';

class OverlayMessage {
  static const Duration defaultDuration = AppConstants.avisoDuration;
  static const double elevation = 8.0;
  static const double radius = 12.0;

  /// Cierre del banner visible. Al mostrar uno nuevo se retira el anterior:
  /// nunca se apilan dos avisos en pantalla.
  static VoidCallback? _dismissCurrent;

  static void show(
    BuildContext context,
    String message,
    Color backgroundColor, {
    Duration? duration,
  }) {
    _dismissCurrent?.call();

    final overlay = Overlay.of(context);

    late OverlayEntry entry;
    var removed = false;
    void removeOnce() {
      if (removed) return;
      removed = true;
      if (entry.mounted) entry.remove();
      if (identical(_dismissCurrent, removeOnce)) _dismissCurrent = null;
    }

    entry = OverlayEntry(
      builder: (context) => _OverlayMessageWidget(
        message: message,
        backgroundColor: backgroundColor,
        duration: duration ?? defaultDuration,
        onDismiss: removeOnce,
      ),
    );

    _dismissCurrent = removeOnce;
    overlay.insert(entry);
  }

  static void success(
    BuildContext context,
    String message, {
    Duration? duration,
  }) {
    show(context, message, Colors.green, duration: duration);
  }

  static void warning(
    BuildContext context,
    String message, {
    Duration? duration,
  }) {
    show(context, message, Colors.orange, duration: duration);
  }

  static void error(
    BuildContext context,
    String message, {
    Duration? duration,
  }) {
    show(context, message, Colors.red, duration: duration);
  }

  static void info(BuildContext context, String message, {Duration? duration}) {
    show(context, message, Colors.blue, duration: duration);
  }
}

class _OverlayMessageWidget extends StatefulWidget {
  final String message;
  final Color backgroundColor;
  final Duration duration;
  final VoidCallback onDismiss;

  const _OverlayMessageWidget({
    required this.message,
    required this.backgroundColor,
    required this.duration,
    required this.onDismiss,
  });

  @override
  State<_OverlayMessageWidget> createState() => _OverlayMessageWidgetState();
}

class _OverlayMessageWidgetState extends State<_OverlayMessageWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  Timer? _timer;
  bool _dismissed = false;

  void _dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    widget.onDismiss();
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();

    _timer = Timer(widget.duration, () {
      if (!mounted) return;
      _controller.reverse().then((_) => _dismiss());
    });
  }

  @override
  void dispose() {
    // Cancela el cierre automático y garantiza que el OverlayEntry siempre se
    // quite, incluso si la ruta se cierra o el banner es reemplazado.
    _timer?.cancel();
    _dismiss();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: SafeArea(
        child: SlideTransition(
          position: _slideAnimation,
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Material(
              elevation: OverlayMessage.elevation,
              borderRadius: BorderRadius.circular(OverlayMessage.radius),
              color: widget.backgroundColor,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: 24,
                  end: 8,
                  top: 8,
                  bottom: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _dismiss,
                        behavior: HitTestBehavior.opaque,
                        child: Text(
                          widget.message,
                          key: const ValueKey('overlay_message'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 20,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('overlay_close_button'),
                      icon: const Icon(Icons.close, size: 22),
                      color: Colors.white,
                      tooltip: 'Cerrar aviso',
                      onPressed: _dismiss,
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
