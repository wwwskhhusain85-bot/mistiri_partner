import 'package:flutter_test/flutter_test.dart';
import 'package:mistiri_partner/utils/job_categories.dart';
import 'package:mistiri_partner/providers/job_provider.dart';

void main() {
  test('partner service categories match the customer app vocabulary', () {
    expect(
      normalizePartnerCategories([
        'Masonary',
        'Tilling',
        'Appliance',
        'AC',
        'Cleaner',
        'Unknown',
      ]),
      ['ac', 'appliances', 'cleaning', 'masonry', 'tiling'],
    );
  });

  test('partner roles are normalized for request matching', () {
    expect(normalizePartnerRole('Helper'), 'helper');
    expect(normalizePartnerRole('Mistiri'), 'mistiri');
  });

  test('assigned job details expose the customer location and phone', () {
    final job = Job(
      id: 'request',
      customerName: 'Customer',
      customerPhone: '',
      location: 'Area',
      address: '',
      dateTime: DateTime(2026),
      issue: 'Repair',
      category: 'AC',
      status: JobStatus.accepted,
    );
    final updated = job.withPrivateDetails({
      'customerName': 'Customer',
      'customerPhone': '12345',
      'address': 'Shared address',
      'latitude': 22.5,
      'longitude': 88.3,
    });
    expect(updated.customerPhone, '12345');
    expect(updated.address, 'Shared address');
    expect(updated.latitude, 22.5);
    expect(updated.longitude, 88.3);
    expect(job.customerPhone, isEmpty);
    expect(job.withPrivateDetails(null).address, isEmpty);
  });
}
