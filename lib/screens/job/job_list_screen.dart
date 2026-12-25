import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/job_provider.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';
import '../../utils/job_actions.dart';
import '../home/widgets/job_card.dart';

class JobListScreen extends StatefulWidget {
  const JobListScreen({super.key});

  @override
  State<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends State<JobListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final jobProvider = Provider.of<JobProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jobs'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppTheme.primaryColor,
          tabs: [
            Tab(text: 'All (${jobProvider.jobs.length})'),
            Tab(text: 'Incoming (${jobProvider.incomingJobs.length + jobProvider.acceptedJobs.length})'),
            Tab(text: 'Done (${jobProvider.doneJobs.length})'),
            Tab(text: 'Cancelled (${jobProvider.cancelledJobs.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildList(jobProvider.jobs),
          _buildList([
            ...jobProvider.acceptedJobs,
            ...jobProvider.incomingJobs,
            ...jobProvider.runningJobs,
          ]),
          _buildList(jobProvider.doneJobs),
          _buildList(jobProvider.cancelledJobs),
        ],
      ),
    );
  }

  Widget _buildList(List<Job> jobs) {
    if (jobs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.work_outline, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'No jobs found',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: jobs.length,
      itemBuilder: (context, index) {
        final job = jobs[index];
        return Padding(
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
            onAccept: job.status == JobStatus.incoming
                ? () async {
                    final provider = context.read<JobProvider>();
                    final success = await provider.acceptJob(job.id);
                    if (context.mounted && !success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(provider.errorMessage ?? 'Could not accept job.')),
                      );
                    }
                  }
                : null,
            onCancel: job.status == JobStatus.accepted
                ? () async {
                    final provider = context.read<JobProvider>();
                    final success = await provider.cancelJob(job.id);
                    if (context.mounted && !success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(provider.errorMessage ?? 'Could not cancel job.')),
                      );
                    }
                  }
                : null,
            onReschedule: job.status == JobStatus.accepted
                ? () => proposeJobReschedule(context, job)
                : null,
            onChat: job.status == JobStatus.incoming ? null : () {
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
        );
      },
    );
  }
}
