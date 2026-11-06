import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'theme/accessibility_controller.dart';
import 'theme/app_colors.dart';
import 'widgets/animated_myo_background.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyoVoiceApp());
}

class MyoVoiceApp extends StatelessWidget {
  const MyoVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccessibilityController.instance,
      builder: (context, _) {
        final a11y = AccessibilityController.instance;

        return MaterialApp(
          title: 'MyoVoice - Your Voice, Your Words',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: Colors.transparent,
            useMaterial3: true,
            colorScheme: ColorScheme.dark(
              primary: AppColors.primaryElectricBlue,
              secondary: AppColors.cyanAccent,
              surface: AppColors.cardBackground,
              error: AppColors.error,
              onPrimary: Colors.white,
              onSecondary: Colors.black,
              onSurface: AppColors.primaryText,
              outline: a11y.highContrast
                  ? AppColors.borderHighContrast
                  : AppColors.borders,
            ),
            cardTheme: CardThemeData(
              color: AppColors.cardBackground,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: a11y.highContrast
                      ? AppColors.borderHighContrast
                      : AppColors.borders,
                  width: a11y.highContrast ? 1.5 : 1.0,
                ),
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryElectricBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14 * a11y.textScale,
                ),
              ),
            ),
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.cyanAccent,
                side: const BorderSide(color: AppColors.borders),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: AppColors.elevatedSurface.withValues(alpha: 0.6),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.borders),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: a11y.highContrast
                      ? AppColors.borderHighContrast
                      : AppColors.borders,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: AppColors.cyanAccent,
                  width: 1.5,
                ),
              ),
              labelStyle: const TextStyle(color: AppColors.secondaryText),
              hintStyle: const TextStyle(color: AppColors.secondaryText),
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: AppColors.cardBackground,
              indicatorColor:
                  AppColors.cyanAccent.withValues(alpha: 0.2),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return const TextStyle(
                    color: AppColors.cyanAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  );
                }
                return const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                );
              }),
            ),
          ),
          builder: (context, child) {
            // Apply global accessibility text scaling
            final mediaQuery = MediaQuery.of(context);
            final scaledData = mediaQuery.copyWith(
              textScaler: TextScaler.linear(a11y.textScale),
            );

            return MediaQuery(
              data: scaledData,
              child: AnimatedMyoBackground(
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: const WelcomeScreen(),
        );
      },
    );
  }
}
