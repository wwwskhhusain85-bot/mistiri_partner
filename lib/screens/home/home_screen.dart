import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/job_provider.dart';
import '../../providers/location_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';
import '../../utils/job_actions.dart';
import 'location_picker_screen.dart';
import 'notifications_screen.dart';
import 'widgets/job_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onOpenAccount, this.onOpenJobs});

  final VoidCallback? onOpenAccount;
  final VoidCallback? onOpenJobs;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final jobProvider = Provider.of<JobProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              color: Colors.white,
              child: Row(
                children: [
                  // Welcome + Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          auth.name ?? 'Mistiri Partner',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Notification
                  IconButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      );
                    },
                    icon: Stack(
                      children: [
                        const Icon(Icons.notifications_outlined, size: 28),
                        if (jobProvider.incomingJobs.isNotEmpty) Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppTheme.errorColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Profile
                  GestureDetector(
                    onTap: onOpenAccount ??
                        () => Navigator.pushNamed(context, AppRoutes.account),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.15),
                      backgroundImage: auth.profilePic != null
                          ? NetworkImage(auth.profilePic!)
                          : null,
                      child: auth.profilePic == null
                          ? Text(
                              (auth.name ?? 'M')[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            )
                          : null,
                    ),
                  ),
                ],
              ),
            ),

            // Location + Online Toggle
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showLocationPicker(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.location_on,
                                color: AppTheme.primaryColor, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                locationProvider.currentLocation,
                                style: const TextStyle(fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.keyboard_arrow_down, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Online / Offline Toggle
                  GestureDetector(
                    onTap: () async {
                      try {
                        await auth.refreshUserData();
                        if (!context.mounted) return;
                        if (!auth.isApproved) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Your partner profile is awaiting approval.'),
                            ),
                          );
                          return;
                        }
                        await auth.toggleOnlineStatus();
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Could not update online status: $error')),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: auth.isOnline
                            ? AppTheme.successColor.withOpacity(0.15)
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: auth.isOnline
                              ? AppTheme.successColor
                              : Colors.grey.shade400,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: auth.isOnline
                                  ? AppTheme.successColor
                                  : Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            auth.isOnline ? 'Online' : 'Offline',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: auth.isOnline
                                  ? AppTheme.successColor
                                  : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Advertise Banner
                    Container(
                      height: 120,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1A73E8), Color(0xFF4285F4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -20,
                            bottom: -20,
                            child: Icon(
                              Icons.handyman,
                              size: 100,
                              color: Colors.white.withOpacity(0.15),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Boost Your Earnings!',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Stay online more to get more jobs',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Running Job
                    if (jobProvider.currentRunningJob != null) ...[
                      const Text(
                        'Running Job',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      JobCard(
                        job: jobProvider.currentRunningJob!,
                        isRunning: true,
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.jobDetails,
                            arguments: {
                              'jobId': jobProvider.currentRunningJob!.id,
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Accepted / Incoming Jobs
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Incoming / Accepted Jobs',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        TextButton(
                          onPressed: onOpenJobs ??
                              () => Navigator.pushNamed(context, AppRoutes.jobList),
                          child: const Text('See All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (jobProvider.incomingJobs.isEmpty &&
                        jobProvider.acceptedJobs.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(30),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.work_off_outlined,
                                size: 48, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              'No incoming jobs right now',
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Stay online to receive jobs',
                              style: TextStyle(
                                  fontSize: 13, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      )
                    else
                      ...[
                        ...jobProvider.acceptedJobs.map(
                          (job) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: JobCard(
                              job: job,
                              onTap: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.jobDetails,
                                  arguments: {'jobId': job.id},
                                );
                              },
                              onAccept: null,
                              onCancel: () async {
                                final success = await jobProvider.cancelJob(job.id);
                                if (context.mounted && !success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(jobProvider.errorMessage ?? 'Could not cancel job.')),
                                  );
                                }
                              },
                              onReschedule: () => proposeJobReschedule(context, job),
                              onChat: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.conversation,
                                  arguments: {
                                    'customerName': job.customerName,
                                    'orderId': job.id,
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                        ...jobProvider.incomingJobs.map(
                          (job) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: JobCard(
                              job: job,
                              onTap: () {
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.jobDetails,
                                  arguments: {'jobId': job.id},
                                );
                              },
                              onAccept: () async {
                                final success = await jobProvider.acceptJob(job.id);
                                if (context.mounted && !success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(jobProvider.errorMessage ?? 'Could not accept job.')),
                                  );
                                }
                              },
                            ),
                          ),
                        ),
                      ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLocationPicker(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const LocationPickerScreen()),
    );
  }
}
