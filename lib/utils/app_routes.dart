import 'package:flutter/material.dart';
import '../screens/auth/language_select_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/otp_screen.dart';
import '../screens/auth/profile_setup_screen.dart';
import '../screens/auth/category_select_screen.dart';
import '../screens/home/main_navigation.dart';
import '../screens/home/home_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../screens/chat/conversation_screen.dart';
import '../screens/job/job_list_screen.dart';
import '../screens/job/job_details_screen.dart';
import '../screens/account/account_screen.dart';
import '../screens/account/account_details_screen.dart';
import '../screens/account/settings_screen.dart';
import '../screens/invoice/invoice_screen.dart';
import '../screens/job/new_job_popup.dart';

class AppRoutes {
  static const String splash = '/';
  static const String languageSelect = '/language';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String profileSetup = '/profile-setup';
  static const String categorySelect = '/category-select';
  static const String mainNav = '/main';
  static const String home = '/home';
  static const String chatList = '/chat-list';
  static const String conversation = '/conversation';
  static const String jobList = '/job-list';
  static const String jobDetails = '/job-details';
  static const String account = '/account';
  static const String accountDetails = '/account-details';
  static const String settings = '/settings';
  static const String invoice = '/invoice';
  static const String newJobPopup = '/new-job';

  static Map<String, WidgetBuilder> routes = {
    languageSelect: (context) => const LanguageSelectScreen(),
    login: (context) => const LoginScreen(),
    otp: (context) => const OtpScreen(),
    profileSetup: (context) => const ProfileSetupScreen(),
    categorySelect: (context) => const CategorySelectScreen(),
    mainNav: (context) => const MainNavigation(),
    home: (context) => const HomeScreen(),
    chatList: (context) => const ChatListScreen(),
    jobList: (context) => const JobListScreen(),
    account: (context) => const AccountScreen(),
    accountDetails: (context) => const AccountDetailsScreen(),
    settings: (context) => const SettingsScreen(),
    invoice: (context) => const InvoiceScreen(),
  };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case conversation:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => ConversationScreen(
            customerName: args?['customerName'] ?? 'Customer',
            orderId: args?['orderId'] ?? '',
          ),
        );
      case jobDetails:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => JobDetailsScreen(
            jobId: args?['jobId'] ?? '',
          ),
        );
      case newJobPopup:
        final args = settings.arguments as Map<String, dynamic>?;
        return MaterialPageRoute(
          builder: (_) => NewJobPopup(
            jobData: args ?? {},
          ),
          fullscreenDialog: true,
        );
      default:
        return null;
    }
  }
}
