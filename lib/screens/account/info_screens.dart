import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/auth_provider.dart';
import '../../utils/app_localizations.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';

enum PolicyType { terms, privacy }

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const _supportEmail = 'supportmistiri123@gmail.com';
  static const _supportPhone = '7980192595';

  Future<void> _openContact(BuildContext context, Uri uri) async {
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
          context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No app is available to open this contact.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open contact: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Help & Support'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Contact support',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: Text(_supportEmail),
                  subtitle: Text(context.tr('Email Support')),
                  onTap: () => _openContact(
                    context,
                    Uri(
                      scheme: 'mailto',
                      path: _supportEmail,
                      queryParameters: {'subject': 'Mistiri Partner support'},
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(_supportPhone),
                  subtitle: Text(context.tr('Call Support')),
                  onTap: () => _openContact(
                    context,
                    Uri(scheme: 'tel', path: _supportPhone),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Frequently asked questions',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const _HelpQuestion(
            question: 'How do I update my profile?',
            answer:
                'Open Account Details, tap the edit button, make your changes, and save.',
          ),
          const _HelpQuestion(
            question: 'How do I change my location?',
            answer:
                'Tap the location selector on Home. You can use GPS, search an address or PIN code, or choose a point on the map.',
          ),
          const _HelpQuestion(
            question: 'How do I contact a customer?',
            answer:
                'Open the conversation for an order and use the call or message controls.',
          ),
          const SizedBox(height: 12),
          Text(
            'For urgent account issues, contact support using the email or phone above.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _HelpQuestion extends StatelessWidget {
  final String question;
  final String answer;

  const _HelpQuestion({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Text(question),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [Align(alignment: Alignment.centerLeft, child: Text(answer))],
      ),
    );
  }
}

class LoginSessionsScreen extends StatelessWidget {
  const LoginSessionsScreen({super.key});

  Future<void> _signOut(BuildContext context, AuthProvider auth) async {
    try {
      await auth.logout();
      if (!context.mounted) return;
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (_) => false,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sign out: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sessionDate = auth.sessionStartedAt == null
        ? 'Not available'
        : DateFormat.yMMMd().add_jm().format(auth.sessionStartedAt!);
    final deviceName = Platform.isAndroid
        ? 'Android device'
        : Platform.isIOS
            ? 'iPhone or iPad'
            : Platform.operatingSystem;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Login Sessions'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.phone_android,
                color: AppTheme.primaryColor,
              ),
              title: Text(context.tr('This device')),
              subtitle: Text(
                '$deviceName\n${context.tr('Signed in')}: $sessionDate',
              ),
              isThreeLine: true,
              trailing: Icon(
                auth.isLoggedIn ? Icons.verified_user : Icons.warning_amber,
                color: auth.isLoggedIn ? AppTheme.successColor : Colors.orange,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This app can manage the session on this device. Remote sessions are not available.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: auth.isLoggedIn ? () => _signOut(context, auth) : null,
            icon: const Icon(Icons.logout),
            label: Text(context.tr('Sign out of this device')),
          ),
        ],
      ),
    );
  }
}

class PolicyScreen extends StatelessWidget {
  final PolicyType type;

  const PolicyScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isPrivacy = type == PolicyType.privacy;
    final title = isPrivacy ? 'Privacy Policy' : 'Terms & Conditions';
    final sections = isPrivacy
        ? const [
            (
              'Information used by the app',
              'The app stores account and profile details, settings, and saved location preferences on the device. Location is accessed only after you choose a location feature and grant permission.',
            ),
            (
              'Location',
              'When you use current location or select a point on the map, the selected coordinates and address are used to set your service area.',
            ),
            (
              'Photos, voice messages, and calls',
              'Photos and voice messages may be uploaded to the configured Cloudinary account. Voice calls use the configured Agora service. Review those providers’ policies before using these features.',
            ),
            (
              'Your choices',
              'You can change app permissions in your device settings and sign out from Login Sessions. Contact support with questions about this draft.',
            ),
          ]
        : const [
            (
              'Using the app',
              'Use Mistiri Partner to manage your service-provider profile, availability, jobs, and customer conversations. Keep your account details accurate and protect access to your device.',
            ),
            (
              'Location and permissions',
              'Location, microphone, and media permissions are requested when you use related features. You can deny or revoke permissions in device settings; some features will then be unavailable.',
            ),
            (
              'Third-party services',
              'Maps, media uploads, authentication, and calls may depend on Google Maps, Cloudinary, Firebase, or Agora configuration and availability.',
            ),
            (
              'Draft notice',
              'This draft is informational only and is not approved legal advice or a final agreement. The app owner must review and replace it with approved terms before public release.',
            ),
          ];

    return Scaffold(
      appBar: AppBar(title: Text(context.tr(title))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'DRAFT — review and approve this content before publishing.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 16),
          for (final section in sections) ...[
            Text(
              section.$1,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(section.$2),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
