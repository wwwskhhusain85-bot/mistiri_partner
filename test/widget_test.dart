import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mistiri_partner/main.dart';
import 'package:mistiri_partner/providers/auth_provider.dart';
import 'package:mistiri_partner/providers/theme_provider.dart';
import 'package:mistiri_partner/providers/language_provider.dart';
import 'package:mistiri_partner/providers/job_provider.dart';
import 'package:mistiri_partner/providers/location_provider.dart';

void main() {
  testWidgets('app builds', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => LanguageProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => JobProvider()),
          ChangeNotifierProvider(create: (_) => LocationProvider()),
        ],
        child: const MistiriPartnerApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 2));
  });
}
