import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';

import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/language_provider.dart';
import 'providers/job_provider.dart';
import 'providers/location_provider.dart';
import 'providers/wallet_provider.dart';
import 'screens/splash_screen.dart';
import 'utils/app_theme.dart';
import 'utils/app_routes.dart';
import 'services/push_token_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
            apiKey: 'AIzaSyD5fwcV-Wynnb02lqiBGALpHkQklSAXmbg',
            authDomain: 'mistiri-b077c.firebaseapp.com',
            databaseURL:
                'https://mistiri-b077c-default-rtdb.asia-southeast1.firebasedatabase.app',
            projectId: 'mistiri-b077c',
            storageBucket: 'mistiri-b077c.firebasestorage.app',
            messagingSenderId: '987929091105',
            appId: '1:987929091105:web:e6318588b333f451bc5760',
            measurementId: 'G-6FLB994SC4',
          )
        : null,
  );
  if (kIsWeb) {
    debugPrint('Web push notifications are not configured.');
  } else {
    await PushTokenService().initialize();
  }

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => JobProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
      ],
      child: const MistiriPartnerApp(),
    ),
  );
}

class MistiriPartnerApp extends StatelessWidget {
  const MistiriPartnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);

    return MaterialApp(
      title: 'Mistiri Partner',
      debugShowCheckedModeBanner: false,
      theme: themeProvider.currentTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeProvider.themeMode,
      locale: languageProvider.locale,
      supportedLocales: const [
        Locale('en'),
        Locale('bn'),
        Locale('hi'),
        Locale('ur'),
        Locale('ml'),
        Locale('as'),
        Locale('ta'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
      routes: AppRoutes.routes,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
