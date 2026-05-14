import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Centralised, app-wide error sink.
///
/// Catches three classes of errors:
///   • Framework errors (`FlutterError.onError`) — build/layout/paint failures.
///   • Async / zone errors (`runZonedGuarded`) — uncaught futures, isolate work.
///   • Platform dispatcher errors (`PlatformDispatcher.instance.onError`) —
///     errors raised by native code or platform channels.
///
/// In release we log redacted info; in debug we forward to the default
/// Flutter logger so the red-screen-of-death is still useful.
class AppErrorHandler {
  AppErrorHandler._();

  static final AppErrorHandler instance = AppErrorHandler._();

  final List<AppErrorRecord> _recent = <AppErrorRecord>[];
  static const int _maxRecent = 50;

  /// Installs the binding-free error sinks (`FlutterError.onError` and
  /// `ErrorWidget.builder`). Safe to call before `ensureInitialized`.
  void install() {
    ErrorWidget.builder = (FlutterErrorDetails details) =>
        _FriendlyErrorScreen(details: details);

    FlutterError.onError = (FlutterErrorDetails details) {
      _record(details.exception, details.stack, source: 'flutter');
      if (kDebugMode) {
        FlutterError.presentError(details);
      }
    };
  }

  /// Installs handlers that require `WidgetsBinding.instance`.
  /// Must be called AFTER `WidgetsFlutterBinding.ensureInitialized`.
  void installBindingHandlers() {
    WidgetsBinding.instance.platformDispatcher.onError =
        (Object error, StackTrace stack) {
      _record(error, stack, source: 'platform');
      return true; // mark handled
    };
  }

  /// Wraps `runApp` so uncaught zone errors are funnelled here too.
  void runGuarded(VoidCallback body) {
    runZonedGuarded<void>(
      body,
      (Object error, StackTrace stack) =>
          _record(error, stack, source: 'zone'),
    );
  }

  /// Manually report a caught error from anywhere in the app
  /// (e.g. a service that wants to log but recover gracefully).
  void reportNonFatal(Object error, [StackTrace? stack]) {
    _record(error, stack, source: 'manual');
  }

  /// Returns a snapshot of recent errors — useful for a future
  /// in-app diagnostics screen.
  List<AppErrorRecord> recentErrors() =>
      List<AppErrorRecord>.unmodifiable(_recent);

  // ── Internals ───────────────────────────────────────────────────────────

  void _record(Object error, StackTrace? stack, {required String source}) {
    final AppErrorRecord record = AppErrorRecord(
      timestamp: DateTime.now(),
      source: source,
      // Truncate to avoid logging large blobs (e.g. OCR buffer fragments).
      summary: _truncate(error.toString(), 240),
    );
    _recent.insert(0, record);
    if (_recent.length > _maxRecent) {
      _recent.removeLast();
    }
    // Hook point for a crash-reporting integration (Sentry, Crashlytics, …).
    // Intentionally not wired here — keep it framework-only.
    developer.log(
      record.summary,
      name: 'AppErrorHandler.$source',
      error: error,
      stackTrace: stack,
    );
  }

  String _truncate(String input, int max) =>
      input.length <= max ? input : '${input.substring(0, max)}…';
}

/// Lightweight record of a captured error. Useful for an
/// in-app diagnostics screen, but never write the full
/// exception text into permanent storage or remote logs.
class AppErrorRecord {
  const AppErrorRecord({
    required this.timestamp,
    required this.source,
    required this.summary,
  });

  final DateTime timestamp;
  final String source;
  final String summary;
}

/// Replacement for Flutter's default red `ErrorWidget`.
/// Keeps the rest of the app running and avoids leaking exception text.
class _FriendlyErrorScreen extends StatelessWidget {
  const _FriendlyErrorScreen({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                size: 56,
                color: AppColors.error,
              ),
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                'The screen failed to render. Please try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              if (kDebugMode) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                // Surfacing details is only safe in debug.
                Text(
                  details.exception.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
