import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/wallet_provider.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';
import 'wallet_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              // Profile Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1A73E8), Color(0xFF4285F4)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    // Profile Pic
                    GestureDetector(
                      onTap: () => _changeProfilePic(context, auth),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white,
                            backgroundImage: auth.profilePic != null
                                ? (auth.profilePic!.startsWith('http')
                                    ? NetworkImage(auth.profilePic!)
                                    : FileImage(File(auth.profilePic!))
                                        as ImageProvider)
                                : null,
                            child: auth.profilePic == null
                                ? Text(
                                    (auth.name ?? 'M')[0].toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor,
                                    ),
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      auth.name ?? 'Mistiri Partner',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'ID: ${auth.userId ?? 'N/A'}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 14,
                      ),
                    ),
                    if (auth.role != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${auth.role} • ${auth.categories.isNotEmpty ? auth.categories.first : ''}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 13),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Stats
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _buildStatCard(
                      'Rating',
                      auth.rating > 0 ? auth.rating.toStringAsFixed(1) : 'New',
                      Icons.star,
                      Colors.amber,
                    ),
                    const SizedBox(width: 12),
                    _buildStatCard(
                      'Today',
                      '—',
                      Icons.today,
                      AppTheme.successColor,
                    ),
                    const SizedBox(width: 12),
                    _buildStatCard(
                      'Total',
                      '—',
                      Icons.account_balance_wallet,
                      AppTheme.primaryColor,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Earnings are unavailable until payment tracking is connected.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),

              // Menu Items
              _buildMenuItem(
                context,
                Icons.person_outline,
                'Account Details',
                () => Navigator.pushNamed(context, AppRoutes.accountDetails),
              ),
              Consumer<WalletProvider>(
                builder: (context, wallet, _) {
                  return ListTile(
                    leading: const Icon(Icons.account_balance_wallet,
                        color: AppTheme.primaryColor),
                    title: const Text('My Wallet'),
                    subtitle: Text(
                      wallet.isAvailable
                          ? 'Wallet balance'
                          : 'Payments unavailable',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const WalletScreen()),
                      );
                    },
                  );
                },
              ),
              _buildMenuItem(
                context,
                Icons.settings_outlined,
                'Settings',
                () => Navigator.pushNamed(context, AppRoutes.settings),
              ),
              _buildMenuItem(
                context,
                Icons.description_outlined,
                'Terms & Conditions',
                () {},
              ),
              _buildMenuItem(
                context,
                Icons.privacy_tip_outlined,
                'Privacy Policy',
                () {},
              ),
              _buildMenuItem(
                context,
                Icons.help_outline,
                'Help & Support',
                () {},
              ),
              _buildMenuItem(
                context,
                Icons.devices,
                'Login Sessions',
                () {},
              ),

              const SizedBox(height: 12),
              const Divider(),

              // Emergency Button
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _EmergencyButton(auth: auth),
              ),

              // Logout
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Logout'),
                          content:
                              const Text('Are you sure you want to logout?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Logout'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true && context.mounted) {
                        await auth.logout();
                        Navigator.pushNamedAndRemoveUntil(
                          context,
                          AppRoutes.login,
                          (_) => false,
                        );
                      }
                    },
                    icon: const Icon(Icons.logout, color: AppTheme.errorColor),
                    label: const Text(
                      'Logout',
                      style: TextStyle(color: AppTheme.errorColor),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.errorColor),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),

              // Developer
              Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Text(
                  'Developer: Sk Husain Bin Kasim',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
      BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primaryColor),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Future<void> _changeProfilePic(
      BuildContext context, AuthProvider auth) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await picker.pickImage(source: source, imageQuality: 70);
    if (picked != null) {
      await auth.updateProfile(profilePic: picked.path);
    }
  }
}

class _EmergencyButton extends StatelessWidget {
  const _EmergencyButton({required this.auth});

  final AuthProvider auth;

  Future<void> _prepareMessage(BuildContext context) async {
    final number = auth.emergencyNumber?.trim() ?? '';
    if (number.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add an emergency number in Account Details first.')),
      );
      return;
    }
    final location = context.read<LocationProvider>();
    final coords = location.latitude != null && location.longitude != null
        ? 'https://maps.google.com/?q=${location.latitude},${location.longitude}'
        : 'Location unavailable';
    final body = 'I need help. My last selected location: $coords';
    final uri = Uri(scheme: 'sms', path: number, queryParameters: {'body': body});
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the messaging app.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open the messaging app: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _prepareMessage(context),
      child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        children: [
          Icon(Icons.emergency, color: Colors.grey.shade600, size: 28),
          const SizedBox(height: 6),
          const Text(
            'Message emergency contact',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          Text(
            'Opens your SMS app; you must send the message.',
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
          ),
        ],
      ),
      ),
    );
  }
}
