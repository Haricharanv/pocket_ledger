import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'providers/expense_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/constants.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PocketLedgerApp());
}

class PocketLedgerApp extends StatelessWidget {
  const PocketLedgerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider()..loadFromStorage(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider()..loadTheme(),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'PocketLedger',
            debugShowCheckedModeBanner: false,
            themeMode: themeProvider.themeMode,

            // ──── Dark Theme ────
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: AppColors.bgPrimary,
              primaryColor: AppColors.accent,
              colorScheme: const ColorScheme.dark(
                primary: AppColors.accent,
                secondary: AppColors.accentSecondary,
                surface: AppColors.bgCard,
                error: AppColors.danger,
              ),
              textTheme: GoogleFonts.interTextTheme(
                ThemeData.dark().textTheme,
              ),
              cardColor: AppColors.bgCard,
              dividerColor: AppColors.divider,
              snackBarTheme: SnackBarThemeData(
                backgroundColor: AppColors.bgSurface,
                contentTextStyle:
                    const TextStyle(color: AppColors.textPrimary),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                behavior: SnackBarBehavior.floating,
              ),
            ),

            // ──── Light Theme ────
            theme: ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: AppColors.bgPrimaryLight,
              primaryColor: AppColors.accent,
              colorScheme: const ColorScheme.light(
                primary: AppColors.accent,
                secondary: AppColors.accentSecondary,
                surface: AppColors.bgCardLight,
                error: AppColors.danger,
              ),
              textTheme: GoogleFonts.interTextTheme(
                ThemeData.light().textTheme,
              ),
              cardColor: AppColors.bgCardLight,
              dividerColor: AppColors.dividerLight,
              snackBarTheme: SnackBarThemeData(
                backgroundColor: AppColors.bgSurfaceLight,
                contentTextStyle:
                    const TextStyle(color: AppColors.textPrimaryLight),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                behavior: SnackBarBehavior.floating,
              ),
            ),

            home: const AppEntryPoint(),
          );
        },
      ),
    );
  }
}

/// Shows splash screen first, then transitions to main app.
class AppEntryPoint extends StatefulWidget {
  const AppEntryPoint({super.key});

  @override
  State<AppEntryPoint> createState() => _AppEntryPointState();
}

class _AppEntryPointState extends State<AppEntryPoint> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return SplashScreen(
        onComplete: () {
          if (mounted) {
            setState(() => _showSplash = false);
          }
        },
      );
    }
    return const HomeScreen();
  }
}
