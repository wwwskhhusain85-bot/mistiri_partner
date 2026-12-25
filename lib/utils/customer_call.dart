import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../providers/job_provider.dart';

Future<void> callCustomer(BuildContext context, String jobId) async {
  final number =
      context.read<JobProvider>().getJobById(jobId)?.customerPhone.trim() ?? '';
  if (number.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Customer phone is unavailable.')),
    );
    return;
  }
  try {
    final opened = await launchUrl(Uri(scheme: 'tel', path: number));
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the phone dialer.')),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open the phone dialer: $error')),
      );
    }
  }
}
