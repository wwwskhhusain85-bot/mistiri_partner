import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/job_provider.dart';
import '../../utils/app_theme.dart';
import '../../utils/app_routes.dart';
import '../../utils/customer_call.dart';
import '../../utils/job_actions.dart';

class JobDetailsScreen extends StatelessWidget {
  final String jobId;

  const JobDetailsScreen({super.key, required this.jobId});

  @override
  Widget build(BuildContext context) {
    final jobProvider = Provider.of<JobProvider>(context);
    final job = jobProvider.getJobById(jobId);

    if (job == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Job Details')),
        body: const Center(child: Text('Job not found')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Job Details'),
        actions: [
          if (job.status == JobStatus.done)
            TextButton(
              onPressed: () {
                Navigator.pushNamed(context, AppRoutes.invoice);
              },
              child: const Text('Invoice'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _statusColor(job.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: _statusColor(job.status)),
                  const SizedBox(width: 12),
                  Text(
                    'Status: ${_statusText(job.status)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _statusColor(job.status),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            _buildSection('Customer Details', [
              _buildInfoRow(Icons.person, 'Name', job.customerName),
              _buildInfoRow(Icons.phone, 'Phone', job.customerPhone),
            ]),
            const SizedBox(height: 20),

            _buildSection('Job Details', [
              _buildInfoRow(Icons.category, 'Category', job.category),
              _buildInfoRow(
                Icons.access_time,
                'Date & Time',
                DateFormat('dd MMM yyyy, hh:mm a').format(job.dateTime),
              ),
              _buildInfoRow(Icons.location_on, 'Location', job.location),
              _buildInfoRow(Icons.home, 'Address', job.address),
            ]),
            const SizedBox(height: 20),

            _buildSection('Issue Description', [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(job.issue, style: const TextStyle(height: 1.5)),
              ),
              if (job.photoUrl?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('Job photo')),
                        body: Center(
                          child: InteractiveViewer(
                            child: Image.network(
                              job.photoUrl!,
                              errorBuilder: (_, __, ___) =>
                                  const Text('Could not load photo.'),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  child: Image.network(
                    job.photoUrl!,
                    height: 160,
                    errorBuilder: (_, __, ___) =>
                        const Text('Could not load photo.'),
                  ),
                ),
              ],
            ]),

            if (job.amount != null) ...[
              const SizedBox(height: 20),
              _buildSection('Payment', [
                _buildInfoRow(
                  Icons.currency_rupee,
                  'Amount',
                  '₹${job.amount!.toStringAsFixed(0)}',
                ),
              ]),
            ],

            const SizedBox(height: 32),

            // Action Buttons
            if (job.status == JobStatus.incoming) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final ok = await jobProvider.acceptJob(job.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Job Accepted' : jobProvider.errorMessage ?? 'Could not accept job.')),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Accept Job'),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (job.status == JobStatus.accepted) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final ok = await jobProvider.startJob(job.id);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(ok ? 'Job Started' : jobProvider.errorMessage ?? 'Could not start job.')),
                    );
                  },
                  child: const Text('Start Job'),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (job.status == JobStatus.running) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, AppRoutes.invoice);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                  ),
                  child: const Text('Complete & Create Invoice'),
                ),
              ),
              const SizedBox(height: 12),
            ],

            if (job.status == JobStatus.accepted)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => proposeJobReschedule(context, job),
                  child: const Text('Reschedule'),
                ),
              ),
            if (job.status != JobStatus.incoming && job.status != JobStatus.cancelled) Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(
                        context,
                        AppRoutes.conversation,
                        arguments: {
                          'customerName': job.customerName,
                          'orderId': job.id,
                        },
                      );
                    },
                    icon: const Icon(Icons.chat),
                    label: const Text('Chat'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => callCustomer(context, job.id),
                    icon: const Icon(Icons.call),
                    label: const Text('Call'),
                  ),
                ),
              ],
            ),

            if (job.status == JobStatus.accepted) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final ok = await jobProvider.cancelJob(job.id);
                    if (!context.mounted) return;
                    if (ok) {
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(jobProvider.errorMessage ?? 'Could not cancel job.')),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                    side: const BorderSide(color: AppTheme.errorColor),
                  ),
                  child: const Text('Cancel Job'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(JobStatus status) {
    switch (status) {
      case JobStatus.incoming:
        return Colors.orange;
      case JobStatus.accepted:
        return AppTheme.primaryColor;
      case JobStatus.running:
        return AppTheme.successColor;
      case JobStatus.done:
        return Colors.grey;
      case JobStatus.cancelled:
        return AppTheme.errorColor;
    }
  }

  String _statusText(JobStatus status) {
    switch (status) {
      case JobStatus.incoming:
        return 'Incoming';
      case JobStatus.accepted:
        return 'Accepted';
      case JobStatus.running:
        return 'Running';
      case JobStatus.done:
        return 'Completed';
      case JobStatus.cancelled:
        return 'Cancelled';
    }
  }
}
