import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../../../providers/job_provider.dart';
import '../../../providers/location_provider.dart';
import '../../../utils/app_theme.dart';

class JobCard extends StatelessWidget {
  final Job job;
  final bool isRunning;
  final VoidCallback? onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onCancel;
  final VoidCallback? onReschedule;
  final VoidCallback? onChat;

  const JobCard({
    super.key,
    required this.job,
    this.isRunning = false,
    this.onTap,
    this.onAccept,
    this.onCancel,
    this.onReschedule,
    this.onChat,
  });

  Color get _statusColor {
    switch (job.status) {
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

  String get _statusText {
    switch (job.status) {
      case JobStatus.incoming:
        return 'Incoming';
      case JobStatus.accepted:
        return 'Accepted';
      case JobStatus.running:
        return 'Running';
      case JobStatus.done:
        return 'Done';
      case JobStatus.cancelled:
        return 'Cancelled';
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = context.watch<LocationProvider>();
    final distance = location.latitude != null &&
            location.longitude != null &&
            job.latitude != null &&
            job.longitude != null
        ? Geolocator.distanceBetween(location.latitude!, location.longitude!,
                job.latitude!, job.longitude!) /
            1000
        : null;
    return Card(
      elevation: isRunning ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isRunning
            ? const BorderSide(color: AppTheme.successColor, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Job request',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _statusText,
                      style: TextStyle(
                        color: _statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Customer
              Row(
                children: [
                  const Icon(Icons.person_outline,
                      size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    job.customerName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Date Time
              Row(
                children: [
                  const Icon(Icons.access_time, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    DateFormat('dd MMM yyyy, hh:mm a').format(job.dateTime),
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Location
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      job.address.isNotEmpty
                          ? job.address
                          : job.location.isNotEmpty
                              ? job.location
                              : 'Location not provided',
                      style:
                          TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (distance != null)
                Padding(
                  padding: const EdgeInsets.only(left: 24, top: 4),
                  child: Text(
                      '${distance.toStringAsFixed(1)} km away (straight line)'),
                ),
              const SizedBox(height: 8),

              // Issue
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  job.issue,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),

              // Category
              Text(
                job.category,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),

              // Action Buttons
              if (job.status == JobStatus.incoming ||
                  job.status == JobStatus.accepted) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (onAccept != null && job.status == JobStatus.incoming)
                      Expanded(
                        child: ElevatedButton(
                          onPressed: onAccept,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.successColor,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Accept',
                              style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    if (onAccept != null && job.status == JobStatus.incoming)
                      const SizedBox(width: 8),
                    if (onReschedule != null)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onReschedule,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Reschedule',
                              style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    if (onReschedule != null) const SizedBox(width: 8),
                    if (onCancel != null)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: onCancel,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            side: const BorderSide(color: AppTheme.errorColor),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Cancel',
                              style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    if (onChat != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: onChat,
                        icon: const Icon(Icons.chat_bubble_outline),
                        style: IconButton.styleFrom(
                          backgroundColor:
                              AppTheme.primaryColor.withOpacity(0.1),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
