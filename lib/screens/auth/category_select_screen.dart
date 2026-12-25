import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';

class CategorySelectScreen extends StatefulWidget {
  const CategorySelectScreen({super.key});

  @override
  State<CategorySelectScreen> createState() => _CategorySelectScreenState();
}

class _CategorySelectScreenState extends State<CategorySelectScreen> {
  String? _selectedMainCategory;
  String? _role; // Mistiri or Helper
  final Set<String> _selectedSubCategories = {};
  bool _isLoading = false;

  final Map<String, Map<String, dynamic>> _categories = {
    'Electrician': {
      'icon': Icons.electrical_services,
      'hasRole': true,
      'subs': [],
    },
    'Masonary': {
      'icon': Icons.foundation,
      'hasRole': true,
      'subs': [],
    },
    'Metal Worker': {
      'icon': Icons.hardware,
      'hasRole': true,
      'subs': [],
    },
    'Carpenter': {
      'icon': Icons.carpenter,
      'hasRole': true,
      'subs': [],
    },
    'Plumber': {
      'icon': Icons.plumbing,
      'hasRole': true,
      'subs': [],
    },
    'Painter': {
      'icon': Icons.format_paint,
      'hasRole': true,
      'subs': [],
    },
    'Tilling': {
      'icon': Icons.grid_on,
      'hasRole': true,
      'subs': [],
    },
    'Appliance': {
      'icon': Icons.kitchen,
      'hasRole': true,
      'subs': [
        'AC',
        'Washing Machine',
        'Fridge',
        'Dish Washer',
        'Cooler',
        'Fan',
        'Others',
      ],
    },
    'Mechanic': {
      'icon': Icons.two_wheeler,
      'hasRole': true,
      'subs': ['Car', 'Bike'],
      'extra': ['Electric', 'Fuel', 'Both'],
    },
    'Cleaner': {
      'icon': Icons.cleaning_services,
      'hasRole': false,
      'subs': [],
    },
  };

  Future<void> _submit() async {
    if (_selectedMainCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final catData = _categories[_selectedMainCategory]!;
    if (catData['hasRole'] == true && _role == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select Mistiri or Helper')),
      );
      return;
    }

    if (catData['subs'] != null &&
        (catData['subs'] as List).isNotEmpty &&
        _selectedSubCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one sub-category')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    final selected = <String>[_selectedMainCategory!];
    selected.addAll(_selectedSubCategories);

    try {
      await auth.setCategories(selected, _role ?? 'Mistiri');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.mainNav);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Your Category')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What type of work do you do?',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Select your primary skill category',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),

                    // Main Categories Grid
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 1.4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: _categories.length,
                      itemBuilder: (context, index) {
                        final entry = _categories.entries.elementAt(index);
                        final isSelected = _selectedMainCategory == entry.key;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedMainCategory = entry.key;
                              _role = null;
                              _selectedSubCategories.clear();
                            });
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.primaryColor.withOpacity(0.1)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.primaryColor
                                    : Colors.grey.shade200,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  entry.value['icon'] as IconData,
                                  size: 32,
                                  color: isSelected
                                      ? AppTheme.primaryColor
                                      : Colors.grey.shade600,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  entry.key,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: isSelected
                                        ? AppTheme.primaryColor
                                        : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // Role Selection (Mistiri / Helper)
                    if (_selectedMainCategory != null &&
                        _categories[_selectedMainCategory]!['hasRole'] == true) ...[
                      const SizedBox(height: 28),
                      const Text(
                        'Select Role',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildRoleCard('Mistiri', Icons.engineering),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildRoleCard('Helper', Icons.support_agent),
                          ),
                        ],
                      ),
                    ],

                    // Sub categories for Appliance / Mechanic
                    if (_selectedMainCategory != null &&
                        (_categories[_selectedMainCategory]!['subs'] as List)
                            .isNotEmpty) ...[
                      const SizedBox(height: 28),
                      Text(
                        _selectedMainCategory == 'Appliance'
                            ? 'Select Appliances (one or more)'
                            : 'Select Vehicle Type',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            (_categories[_selectedMainCategory]!['subs'] as List)
                                .map((sub) {
                          final selected = _selectedSubCategories.contains(sub);
                          return FilterChip(
                            label: Text(sub),
                            selected: selected,
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedSubCategories.add(sub);
                                } else {
                                  _selectedSubCategories.remove(sub);
                                }
                              });
                            },
                            selectedColor:
                                AppTheme.primaryColor.withOpacity(0.2),
                            checkmarkColor: AppTheme.primaryColor,
                          );
                        }).toList(),
                      ),
                    ],

                    // Extra for Mechanic (Electric / Fuel)
                    if (_selectedMainCategory == 'Mechanic') ...[
                      const SizedBox(height: 20),
                      const Text(
                        'Engine Type',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: ['Electric', 'Fuel', 'Both'].map((e) {
                          final selected = _selectedSubCategories.contains(e);
                          return FilterChip(
                            label: Text(e),
                            selected: selected,
                            onSelected: (val) {
                              setState(() {
                                // Only one of these
                                _selectedSubCategories
                                    .removeWhere((s) => ['Electric', 'Fuel', 'Both'].contains(s));
                                if (val) _selectedSubCategories.add(e);
                              });
                            },
                            selectedColor:
                                AppTheme.primaryColor.withOpacity(0.2),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Submit Button
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Complete Registration'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(String title, IconData icon) {
    final isSelected = _role == title;
    return GestureDetector(
      onTap: () => setState(() => _role = title),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryColor.withOpacity(0.1)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: isSelected ? AppTheme.primaryColor : Colors.grey,
                size: 28),
            const SizedBox(height: 6),
            Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected ? AppTheme.primaryColor : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
