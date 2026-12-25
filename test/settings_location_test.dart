import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:mistiri_partner/providers/language_provider.dart';
import 'package:mistiri_partner/providers/location_provider.dart';
import 'package:mistiri_partner/providers/theme_provider.dart';
import 'package:mistiri_partner/providers/auth_provider.dart';
import 'package:mistiri_partner/utils/app_localizations.dart';
import 'package:mistiri_partner/screens/home/location_picker_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('selected theme is applied and persisted', () async {
    final provider = ThemeProvider();

    await provider.setThemeMode(AppThemeMode.green);

    expect(provider.currentTheme.colorScheme.primary, const Color(0xFF0F9D58));
    expect(provider.appThemeMode, AppThemeMode.green);
    expect(
      (await SharedPreferences.getInstance()).getInt('themeMode'),
      AppThemeMode.green.index,
    );
  });

  test('selected language updates app locale and persists', () async {
    final provider = LanguageProvider();

    await provider.setLanguage('hi');

    expect(provider.locale, const Locale('hi'));
    expect(
      (await SharedPreferences.getInstance()).getString('language'),
      'hi',
    );
  });

  test('auth provider rejects a cached session without Firebase auth',
      () async {
    SharedPreferences.setMockInitialValues({
      'isLoggedIn': true,
      'userId': 'saved-user',
    });
    final provider = AuthProvider();

    await provider.initialization;

    expect(provider.isLoggedIn, isFalse);
    expect(provider.userId, isNull);
  });

  testWidgets('localized strings follow the selected app locale',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('hi'),
        supportedLocales: [Locale('en'), Locale('hi')],
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: _LocalizedLabel(),
      ),
    );

    expect(find.text('सेटिंग्स'), findsOneWidget);
  });

  test('changing locations replaces stale coordinates and PIN data', () async {
    final provider = LocationProvider();
    await provider.setLocation(
      locationName: 'Old location',
      lat: 22.5,
      lng: 88.3,
      pincode: '700001',
    );
    await provider.setLocation(
      locationName: 'New location',
      address: 'New address',
    );

    expect(provider.currentLocation, 'New location');
    expect(provider.address, 'New address');
    expect(provider.latitude, isNull);
    expect(provider.longitude, isNull);
    expect(provider.pincode, isNull);
  });

  testWidgets('location picker works without an embedded Maps API key',
      (tester) async {
    final provider = LocationProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: LocationPickerScreen()),
      ),
    );
    await tester.pump();
    expect(find.byType(GoogleMap), findsNothing);
    expect(find.text('Use Current Location'), findsOneWidget);
    expect(find.textContaining('Map view requires'), findsOneWidget);
  });
}

class _LocalizedLabel extends StatelessWidget {
  const _LocalizedLabel();

  @override
  Widget build(BuildContext context) => Text(context.tr('Settings'));
}
