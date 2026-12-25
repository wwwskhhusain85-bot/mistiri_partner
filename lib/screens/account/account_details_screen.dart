import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_theme.dart';

class AccountDetailsScreen extends StatefulWidget {
  const AccountDetailsScreen({super.key});

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _ageController;
  late TextEditingController _addressController;
  late TextEditingController _emergencyController;
  String? _gender;
  bool _isEditing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _phoneController = TextEditingController(text: auth.phoneNumber ?? '');
    _emailController = TextEditingController(text: auth.email ?? '');
    _ageController = TextEditingController(text: auth.age?.toString() ?? '');
    _addressController = TextEditingController(text: auth.address ?? '');
    _emergencyController =
        TextEditingController(text: auth.emergencyNumber ?? '');
    _gender = auth.gender;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    _emergencyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    final auth = Provider.of<AuthProvider>(context, listen: false);
    await auth.updateProfile(
      age: int.tryParse(_ageController.text),
      gender: _gender,
      address: _addressController.text.trim(),
      emergencyNumber: _emergencyController.text.trim(),
    );
    setState(() {
      _isLoading = false;
      _isEditing = false;
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Details'),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            )
          else
            TextButton(
              onPressed: _isLoading ? null : _save,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildField(
              'Name',
              auth.name ?? '',
              Icons.person,
              enabled: false,
            ),
            _buildField(
              'Phone Number',
              null,
              Icons.phone,
              controller: _phoneController,
              enabled: _isEditing,
            ),
            _buildField(
              'Email',
              null,
              Icons.email,
              controller: _emailController,
              enabled: _isEditing,
            ),
            _buildField(
              'Age',
              null,
              Icons.cake,
              controller: _ageController,
              enabled: _isEditing,
              keyboardType: TextInputType.number,
            ),
            // Gender
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Gender',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: ['Male', 'Female', 'Other'].map((g) {
                final selected = _gender == g;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(g),
                    selected: selected,
                    onSelected:
                        _isEditing ? (_) => setState(() => _gender = g) : null,
                    selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _buildField(
              'Address',
              null,
              Icons.home,
              controller: _addressController,
              enabled: _isEditing,
              maxLines: 2,
            ),
            _buildField(
              'Emergency Number',
              null,
              Icons.emergency,
              controller: _emergencyController,
              enabled: _isEditing,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Payments',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance,
                    color: AppTheme.primaryColor),
                title: const Text('Payments unavailable'),
                subtitle: const Text(
                  'Payment methods are disabled until a payment service is connected.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    String? value,
    IconData icon, {
    TextEditingController? controller,
    bool enabled = true,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        initialValue: controller == null ? value : null,
        enabled: enabled,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
      ),
    );
  }
}
