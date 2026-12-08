import 'dart:async';

import 'package:flutter/material.dart';

import 'package:signvoice/core/app_scope.dart';
import 'package:signvoice/core/constants/app_spacing.dart';
import 'package:signvoice/core/theme/app_colors.dart';
import 'package:signvoice/features/recognition/domain/landmarker_settings.dart';
import 'package:signvoice/features/recognition/presentation/landmark_overlay.dart';
import 'package:signvoice/features/recognition/presentation/recognition_session.dart';
import 'package:signvoice/features/translate/presentation/widgets/recognition_message.dart';

/// The camera preview with the landmark overlay, the top controls (close,
/// "Live", camera switch, options) and the status layer with hints and the
/// error states of plan 13.5. Used by the live and practice screens.
class LiveCameraView extends StatelessWidget {
  const LiveCameraView({
    super.key,
    required this.session,
    required this.showOverlay,
    this.onOptions,
  });

  final RecognitionSession session;
  final bool showOverlay;

  /// Opens the options sheet; no options button when null.
  final VoidCallback? onOptions;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ValueListenableBuilder(
          valueListenable: session.frame,
          builder: (context, frame, _) {
            final aspect = frame == null
                ? 3 / 4
                : frame.imageWidth / frame.imageHeight;
            return Center(
              child: AspectRatio(
                aspectRatio: aspect,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ExcludeSemantics(child: session.source.buildPreview()),
                    if (showOverlay)
                      LandmarkOverlay(
                        frame: frame,
                        mirrored: session.source.previewMirrored,
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        ListenableBuilder(
          listenable: Listenable.merge([session.status, session.slow]),
          builder: (context, _) => _StatusLayer(session: session),
        ),
        if (session.diagnostics)
          Positioned(
            left: AppSpacing.sm,
            right: AppSpacing.sm,
            top: MediaQuery.paddingOf(context).top + 72,
            child: ExcludeSemantics(
              child: ValueListenableBuilder(
                valueListenable: session.diagnosticText,
                builder: (context, text, _) => text == null
                    ? const SizedBox.shrink()
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.ink.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Text(
                            text,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: AppColors.onDark),
                          ),
                        ),
                      ),
              ),
            ),
          ),
        // Positioned: under StackFit.expand the row would get the whole
        // height and centre its buttons vertically.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  _RoundButton(
                    tooltip: 'Close',
                    icon: Icons.close_rounded,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ValueListenableBuilder(
                    valueListenable: session.status,
                    builder: (context, status, _) =>
                        _LiveIndicator(visible: _isLive(status)),
                  ),
                  const Spacer(),
                  // The camera restarts on a switch, so the status changes and the
                  // label follows the camera now in use.
                  ValueListenableBuilder(
                    valueListenable: session.status,
                    builder: (context, _, _) => _RoundButton(
                      tooltip: session.facing == CameraFacing.front
                          ? 'Use the back camera'
                          : 'Use the front camera',
                      icon: Icons.cameraswitch_outlined,
                      onPressed: () => unawaited(session.switchCamera()),
                    ),
                  ),
                  if (onOptions case final open?) ...[
                    const SizedBox(width: AppSpacing.sm),
                    _RoundButton(
                      tooltip: 'Options',
                      icon: Icons.tune_rounded,
                      onPressed: open,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

bool _isLive(RecognitionStatus status) => switch (status) {
  RecognitionStatus.warmingUp ||
  RecognitionStatus.running ||
  RecognitionStatus.noHands ||
  RecognitionStatus.noShoulders => true,
  _ => false,
};

/// Loading, paused and error messages, or a hint while running.
class _StatusLayer extends StatelessWidget {
  const _StatusLayer({required this.session});

  final RecognitionSession session;

  @override
  Widget build(BuildContext context) {
    final permissions = AppScope.of(context).platform.cameraPermissions;
    final status = session.status.value;
    switch (status) {
      case RecognitionStatus.loading:
        return const _Scrim(
          child: RecognitionMessage(
            busy: true,
            icon: Icons.videocam_outlined,
            title: 'Starting the camera',
            message: 'Loading hand tracking and the sign model.',
          ),
        );
      case RecognitionStatus.paused:
        return _Scrim(
          child: RecognitionMessage(
            icon: Icons.pause_rounded,
            title: 'Paused',
            message: 'The camera is off while SignVoice is in the background.',
            actionLabel: 'Resume',
            onAction: () => unawaited(session.start(ask: false)),
          ),
        );
      case RecognitionStatus.error:
        return _Scrim(child: _errorMessage(permissions.openSettings));
      case RecognitionStatus.warmingUp:
        return const _Hint(text: 'Getting ready');
      case RecognitionStatus.noShoulders:
        return const _Hint(
          text: 'Step back so your head and shoulders are in view',
        );
      case RecognitionStatus.noHands:
        return const _Hint(text: 'Sign with your hands in view');
      case RecognitionStatus.running:
        if (session.slow.value) {
          return const _Hint(text: 'Phone is warm, results may be slower');
        }
        return const SizedBox.shrink();
    }
  }

  Widget _errorMessage(Future<void> Function() openSettings) {
    final error = session.error;
    final detail = error?.detail ?? '';
    void retry() => unawaited(session.start());
    return switch (error?.kind) {
      RecognitionErrorKind.permissionDenied => RecognitionMessage(
        icon: Icons.no_photography_outlined,
        title: 'Camera access is needed',
        message:
            'SignVoice reads signs from the camera. Frames are processed on '
            'this phone and never saved or uploaded.',
        actionLabel: 'Allow camera',
        onAction: retry,
      ),
      RecognitionErrorKind.permissionPermanentlyDenied => RecognitionMessage(
        icon: Icons.no_photography_outlined,
        title: 'Camera access is off',
        message:
            'Turn on the camera permission for SignVoice in the app settings, '
            'then come back.',
        actionLabel: 'Open settings',
        onAction: () => unawaited(openSettings()),
      ),
      RecognitionErrorKind.permissionRestricted => const RecognitionMessage(
        icon: Icons.block_rounded,
        title: 'The camera is blocked',
        message:
            'A device policy or parental control blocks the camera on this '
            'phone.',
      ),
      RecognitionErrorKind.cameraUnavailable => RecognitionMessage(
        icon: Icons.videocam_off_outlined,
        title: 'The camera is busy',
        message:
            'Another app may be using the camera. Close it, then try again.',
        actionLabel: 'Try again',
        onAction: retry,
      ),
      RecognitionErrorKind.landmarkerFailed => RecognitionMessage(
        icon: Icons.back_hand_outlined,
        title: 'Hand tracking could not start',
        message: _withDetail(
          'Try again. If it keeps failing, restart the phone.',
          detail,
        ),
        actionLabel: 'Try again',
        onAction: retry,
      ),
      RecognitionErrorKind.modelInvalid => RecognitionMessage(
        icon: Icons.report_outlined,
        title: 'The sign model could not be loaded',
        message: _withDetail('Install the latest SignVoice build.', detail),
      ),
      RecognitionErrorKind.processingFailed || null => RecognitionMessage(
        icon: Icons.report_outlined,
        title: 'Recognition stopped',
        message: _withDetail('Reading the camera failed. Try again.', detail),
        actionLabel: 'Try again',
        onAction: retry,
      ),
    };
  }

  static String _withDetail(String text, String detail) =>
      detail.isEmpty ? text : '$text\n\nDetails: $detail';
}

/// Darkens the preview behind a message.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.88),
      child: child,
    );
  }
}

/// A short hint at the bottom of the camera area.
class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.ink.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: AppColors.onDark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Live": the camera is processing. Nothing is recorded, so it is not a
/// recording badge (plan 14.4).
class _LiveIndicator extends StatelessWidget {
  const _LiveIndicator({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.live,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              'Live',
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: AppColors.onDark),
            ),
          ],
        ),
      ),
    );
  }
}

/// A round icon button that stays readable on any preview.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.ink.withValues(alpha: 0.9),
        foregroundColor: AppColors.onDark,
        minimumSize: const Size.square(48),
      ),
      icon: Icon(icon),
    );
  }
}
