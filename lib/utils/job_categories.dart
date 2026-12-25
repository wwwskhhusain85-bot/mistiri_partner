const _partnerCategoryAliases = <String, String>{
  'electrician': 'electrician',
  'masonary': 'masonry',
  'masonry': 'masonry',
  'metal worker': 'metalwork',
  'metalwork': 'metalwork',
  'carpenter': 'carpenter',
  'plumber': 'plumber',
  'painter': 'painting',
  'painting': 'painting',
  'tilling': 'tiling',
  'tiling': 'tiling',
  'appliance': 'appliances',
  'appliances': 'appliances',
  'washing machine': 'appliances',
  'fridge': 'appliances',
  'dish washer': 'appliances',
  'cooler': 'appliances',
  'fan': 'appliances',
  'others': 'appliances',
  'ac': 'ac',
  'mechanic': 'mechanic',
  'cleaner': 'cleaning',
  'cleaning': 'cleaning',
};

List<String> normalizePartnerCategories(Iterable<String> categories) {
  final normalized = <String>{};
  for (final category in categories) {
    final value = _partnerCategoryAliases[category.trim().toLowerCase()];
    if (value != null) normalized.add(value);
  }
  return normalized.toList()..sort();
}

String normalizePartnerRole(String role) =>
    role.trim().toLowerCase() == 'helper' ? 'helper' : 'mistiri';
