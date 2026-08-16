import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/services/local_cache_service.dart';
import 'router/router.dart';

/// Global border radius constant used consistently across card/container widgets.
const double kBorderRadius = 20.0;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inisialisasi locale Indonesia untuk format tanggal & angka.
  await initializeDateFormatting('id_ID', null);
  // Load environment variables dari .env
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {}

  // Inisialisasi SharedPreferences untuk offline caching
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const FinanceAgendaApp(),
    ),
  );
}

class FinanceAgendaApp extends ConsumerWidget {
  const FinanceAgendaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Consume the GoRouter instance from the Riverpod provider.
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Finance & Agenda',
      debugShowCheckedModeBanner: false,
      // Wajib untuk showDatePicker / showTimePicker dengan locale Indonesia
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('id', 'ID'),
        Locale('en', 'US'),
      ],
      locale: const Locale('id', 'ID'),
      theme: ThemeData(
        useMaterial3: true,
        // Teal/Emerald primary seed color as per design spec.
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00897B),
        ),
        // Apply Google Fonts Poppins as the app-wide text theme.
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      routerConfig: router,
    );
  }
}
