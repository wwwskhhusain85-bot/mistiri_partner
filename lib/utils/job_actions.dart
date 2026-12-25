import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/job_provider.dart';

Future<void> proposeJobReschedule(BuildContext context, Job job) async {
  if (job.proposedDateTime != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('A proposal is already awaiting approval.')),
    );
    return;
  }
  final now = DateTime.now();
  final lastDate = now.add(const Duration(days: 365));
  final date = await showDatePicker(
    context: context,
    initialDate: job.dateTime.isBefore(now)
        ? now
        : job.dateTime.isAfter(lastDate) ? lastDate : job.dateTime,
    firstDate: now,
    lastDate: lastDate,
  );
  if (date == null || !context.mounted) return;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(job.dateTime),
  );
  if (time == null || !context.mounted) return;

  final proposed = DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
  if (!proposed.isAfter(DateTime.now())) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Choose a future time.')),
    );
    return;
  }

  final formatted = DateFormat('dd MMM yyyy, hh:mm a').format(proposed);
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Propose a new time?'),
      content: Text(
        'The customer must approve the new appointment time: $formatted',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Send proposal'),
        ),
      ],
    ),
  );
  if (confirm != true || !context.mounted) return;

  final success =
      await context.read<JobProvider>().proposeReschedule(job.id, proposed);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        success
            ? 'Reschedule proposal sent to the customer.'
            : context.read<JobProvider>().errorMessage ??
                'Could not send the reschedule proposal.',
      ),
    ),
  );
}
