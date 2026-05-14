import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/di/injector.dart';
import 'core/error_handler/app_error_handler.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/home/presentation/pages/home_page.dart';

void main() {
  // Install Flutter / platform error sinks first.
  AppErrorHandler.instance.install();

  // Everything that touches the binding or runApp must live in the same
  // zone — otherwise Flutter sees a zone mismatch and refuses to render.
  AppErrorHandler.instance.runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    // Now that the binding exists, wire up binding-dependent error sinks.
    AppErrorHandler.instance.installBindingHandlers();

    Object? bootstrapError;
    try {
      await Hive.initFlutter();
      await configureDependencies();
      await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } catch (e, st) {
      // Don't let a bootstrap failure leave the user with a white screen.
      AppErrorHandler.instance.reportNonFatal(e, st);
      bootstrapError = e;
    }

    runApp(bootstrapError == null
        ? const CardPassbookScannerApp()
        : _BootstrapFailureApp(error: bootstrapError));
  });
}

class CardPassbookScannerApp extends StatelessWidget {
  const CardPassbookScannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Card & Passbook Scanner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const HomePage(),
    );
  }
}

class _BootstrapFailureApp extends StatelessWidget {
  const _BootstrapFailureApp({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.error_outline_rounded,
                    color: AppColors.error, size: 56),
                const SizedBox(height: 12),
                const Text(
                  'Could not start the app',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
