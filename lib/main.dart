import 'package:flutter/material.dart';
import 'package:flutter_application_1/pages/pmb_connect_app.dart';
import 'package:flutter_application_1/services/pmb_api.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({this.api, super.key});

  final PmbApi? api;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF315BC7);
    const pink = Color(0xFFE45B9A);
    const purple = Color(0xFF7455C7);
    const surface = Color(0xFFF7F8FC);
    final baseTextTheme = ThemeData.light().textTheme;
    final colorScheme =
        ColorScheme.fromSeed(seedColor: primary, surface: surface).copyWith(
          primary: primary,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFE8EDFF),
          secondary: pink,
          onSecondary: Colors.white,
          secondaryContainer: const Color(0xFFFCE8F2),
          tertiary: purple,
          onTertiary: Colors.white,
          tertiaryContainer: const Color(0xFFEDE8FA),
        );

    return MaterialApp(
      title: 'PMB Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        fontFamily: 'SourceSans3',
        textTheme: baseTextTheme.copyWith(
          displayLarge: baseTextTheme.displayLarge?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          displayMedium: baseTextTheme.displayMedium?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontFamily: 'Lora',
            fontWeight: FontWeight.w700,
          ),
        ),
        scaffoldBackgroundColor: surface,
        appBarTheme: const AppBarTheme(
          backgroundColor: surface,
          foregroundColor: Color(0xFF252A3A),
          surfaceTintColor: Colors.transparent,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shadowColor: const Color(0x267455C7),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0x1A7455C7)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE1F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE1F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: pink, width: 1.6),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style:
              FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                overlayColor: const Color(0x33E45B9A),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ).copyWith(
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style:
              OutlinedButton.styleFrom(
                foregroundColor: purple,
                overlayColor: const Color(0x22E45B9A),
                side: const BorderSide(color: Color(0x667455C7)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ).copyWith(
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
        ),
        textButtonTheme: TextButtonThemeData(
          style:
              TextButton.styleFrom(
                foregroundColor: primary,
                overlayColor: const Color(0x22E45B9A),
              ).copyWith(
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(overlayColor: const Color(0x22E45B9A))
              .copyWith(
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
        ),
        listTileTheme: ListTileThemeData(
          mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.click),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFEDE8FA),
          elevation: 4,
        ),
        splashFactory: InkRipple.splashFactory,
        splashColor: Color(0x33E45B9A),
        highlightColor: Color(0x12EDE8FA),
        useMaterial3: true,
      ),
      home: PmbConnectApp(api: api ?? LaravelPmbApi()),
    );
  }
}
