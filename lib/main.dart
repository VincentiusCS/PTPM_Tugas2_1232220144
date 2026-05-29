import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'providers/theme_provider.dart';
import 'providers/transaction_provider.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/dashboard_screen.dart';
import 'services/currency_service.dart';
import 'services/storage_service.dart';

/// App entry point.
///
/// Wires the persistence and currency services, primes the
/// [TransactionProvider] with the on-disk transaction list before the
/// first frame (Req 1.1), and exposes both the provider and the
/// currency service through `MultiProvider` so every screen reads from
/// a single source of truth (Req 7.1).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = HiveStorageService();
  await storage.init();

  final currencyService = HttpCurrencyService(http.Client());

  final themeProvider = ThemeProvider();
  await themeProvider.init();

  final provider = TransactionProvider(storage);
  await provider.load();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<TransactionProvider>.value(value: provider),
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        Provider<CurrencyService>.value(value: currencyService),
      ],
      child: const SmartExpenseTrackerApp(),
    ),
  );
}

/// Root widget of the Smart Expense Tracker application.
///
/// Configures the Material theme and the named-route table used by
/// the Dashboard's AppBar actions (Req 1.6) and FloatingActionButton
/// (Req 1.7). The [TransactionDetailScreen] is intentionally absent
/// from the named-route table because it requires a
/// `TransactionModel` argument — `HistoryScreen` opens it via
/// `MaterialPageRoute` instead.
class SmartExpenseTrackerApp extends StatelessWidget {
  const SmartExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'Management Keuangan Kontrakan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: themeProvider.themeMode,
      initialRoute: '/',
      routes: {
        '/': (_) => const DashboardScreen(),
        '/add': (_) => const AddTransactionScreen(),
      },
    );
  }
}
