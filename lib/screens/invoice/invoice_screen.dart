import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../providers/job_provider.dart';
import '../../utils/app_theme.dart';

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  // Editable line items
  final List<Map<String, dynamic>> _items = [
    {
      'description': TextEditingController(text: ''),
      'quantity': TextEditingController(text: '1'),
      'rate': TextEditingController(text: ''),
    },
  ];

  final _discountController = TextEditingController(text: '0');
  final _platformFeeController = TextEditingController(text: '50');

  String? _workPhotoPath;
  bool _isLoading = false;
  bool _showPreview = false;

  final ImagePicker _picker = ImagePicker();

  final DateTime _invoiceDate = DateTime.now();

  double get _subtotal {
    double sum = 0;
    for (var item in _items) {
      final qty = double.tryParse(item['quantity'].text) ?? 0;
      final rate = double.tryParse(item['rate'].text) ?? 0;
      sum += qty * rate;
    }
    return sum;
  }

  double get _discount => double.tryParse(_discountController.text) ?? 0;
  double get _platformFee => double.tryParse(_platformFeeController.text) ?? 0;
  double get _grandTotal => (_subtotal - _discount) + _platformFee;

  @override
  void dispose() {
    for (var item in _items) {
      item['description'].dispose();
      item['quantity'].dispose();
      item['rate'].dispose();
    }
    _discountController.dispose();
    _platformFeeController.dispose();
    super.dispose();
  }

  void _addItem() {
    setState(() {
      _items.add({
        'description': TextEditingController(),
        'quantity': TextEditingController(text: '1'),
        'rate': TextEditingController(),
      });
    });
  }

  void _removeItem(int index) {
    if (_items.length <= 1) return;
    setState(() {
      _items[index]['description'].dispose();
      _items[index]['quantity'].dispose();
      _items[index]['rate'].dispose();
      _items.removeAt(index);
    });
  }

  Future<void> _pickWorkPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppTheme.primaryColor),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTheme.primaryColor),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 75);
    if (picked != null) {
      setState(() => _workPhotoPath = picked.path);
    }
  }

  Future<void> _completeAndSave() async {
    // Basic validation
    bool hasValidItem = false;
    for (var item in _items) {
      if ((item['description'] as TextEditingController).text.trim().isNotEmpty &&
          (double.tryParse(item['rate'].text) ?? 0) > 0) {
        hasValidItem = true;
        break;
      }
    }
    if (!hasValidItem) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one service item with description & rate')),
      );
      return;
    }
    if (!_grandTotal.isFinite || _grandTotal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The total must be greater than zero.')),
      );
      return;
    }

    final jobProvider = Provider.of<JobProvider>(context, listen: false);
    final runningJob = jobProvider.currentRunningJob;
    if (runningJob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There is no active job to complete.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final completed = await jobProvider.completeJob(
        runningJob.id,
        amount: _grandTotal,
      );
      if (!mounted) return;
      if (!completed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              jobProvider.errorMessage ?? 'The job could not be completed.',
            ),
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job completed. Payment is not recorded in the app.'),
          backgroundColor: AppTheme.successColor,
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showPreview) {
      return _buildInvoicePreview();
    }
    return _buildEditForm();
  }

  // ───────────────────────── EDIT FORM ─────────────────────────
  Widget _buildEditForm() {
    final auth = Provider.of<AuthProvider>(context);
    final jobProvider = Provider.of<JobProvider>(context);
    final job = jobProvider.currentRunningJob;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Complete Job'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _showPreview = true),
            icon: const Icon(Icons.visibility_outlined, size: 20),
            label: const Text('Preview'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header card
            _sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.handyman_rounded,
                            color: AppTheme.primaryColor, size: 26),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MISTIRI – JOB COST SUMMARY',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                            Text(
                              'subtle service icon',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _metaRow('Date', DateFormat('dd MMM yyyy').format(_invoiceDate)),
                  _metaRow('Status', 'PENDING', valueColor: Colors.orange),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Provider + Customer
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('PROVIDER DETAILS',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor)),
                        const SizedBox(height: 10),
                        _infoText('Mistiri Partner: ${auth.name ?? "—"}'),
                        _infoText('ID: ${auth.userId ?? "—"}'),
                        _infoText('Phone: ${auth.phoneNumber ?? "—"}'),
                        _infoText(
                            'Category: ${auth.categories.isNotEmpty ? auth.categories.first : "—"}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('CUSTOMER DETAILS',
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor)),
                        const SizedBox(height: 10),
                        _infoText('Customer: ${job?.customerName ?? "—"}'),
                        _infoText('Phone: ${job?.customerPhone ?? "—"}'),
                        _infoText('Location: ${job?.location ?? "—"}'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Work Photo Upload
            _sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'WORK PHOTO (After Service)',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _pickWorkPhoto,
                    child: Container(
                      height: 140,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        image: _workPhotoPath != null
                            ? DecorationImage(
                                image: FileImage(File(_workPhotoPath!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _workPhotoPath == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined,
                                    size: 36, color: Colors.grey.shade500),
                                const SizedBox(height: 8),
                                Text(
                                  'Upload work photo (Camera / Gallery)',
                                  style: TextStyle(
                                      fontSize: 13, color: Colors.grey.shade600),
                                ),
                              ],
                            )
                          : Align(
                              alignment: Alignment.topRight,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                ),
                                onPressed: () =>
                                    setState(() => _workPhotoPath = null),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Service Items
            _sectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SERVICE DETAILS & BREAKDOWN',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(_items.length, (index) {
                    return _buildItemEditor(index);
                  }),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _addItem,
                    icon: const Icon(Icons.add_circle_outline, size: 20),
                    label: const Text('Add Item'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Totals
            _sectionCard(
              child: Column(
                children: [
                  _totalRow('Subtotal', _subtotal),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(child: Text('Discount (₹)')),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _discountController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(child: Text('Platform / Tax Fee (₹)')),
                      SizedBox(
                        width: 100,
                        child: TextField(
                          controller: _platformFeeController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.right,
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding:
                                EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            border: OutlineInputBorder(),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'GRAND TOTAL',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₹${_grandTotal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            _sectionCard(
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppTheme.primaryColor),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment collection is not available in the app.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : () => _completeAndSave(),
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(_isLoading ? 'Saving...' : 'Complete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.successColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _showPreview = true),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Preview & Print'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildItemEditor(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: AppTheme.primaryColor,
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _items[index]['description'],
                  decoration: const InputDecoration(
                    hintText: 'Describe the work / service / spare part...',
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                  maxLines: 2,
                  style: const TextStyle(fontSize: 14),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              if (_items.length > 1)
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppTheme.errorColor, size: 20),
                  onPressed: () => _removeItem(index),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _items[index]['rate'],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Rate (₹)',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _items[index]['quantity'],
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Qty',
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '₹${((double.tryParse(_items[index]['rate'].text) ?? 0) * (double.tryParse(_items[index]['quantity'].text) ?? 0)).toStringAsFixed(0)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────────────────── PREVIEW (matches image design) ─────────────────────────
  Widget _buildInvoicePreview() {
    final auth = Provider.of<AuthProvider>(context);
    final jobProvider = Provider.of<JobProvider>(context);
    final job = jobProvider.currentRunningJob;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Cost Summary Preview'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _showPreview = false),
        ),
        actions: [
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // Top blue bar
              Container(
                width: double.infinity,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A73E8),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    const Center(
                      child: Text(
                        'MISTIRI – SERVICE INVOICE',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Logo + Invoice meta
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Logo
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A73E8).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.settings,
                                  color: Color(0xFF1A73E8), size: 24),
                            ),
                            const SizedBox(width: 10),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MISTIRI',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A73E8),
                                    letterSpacing: 1,
                                  ),
                                ),
                                Text(
                                  'subtle service icon',
                                  style: TextStyle(
                                      fontSize: 10, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Spacer(),
                        // Invoice info
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              'JOB COST SUMMARY',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            const SizedBox(height: 4),
                            _previewMeta('Date:',
                                DateFormat('dd MMM yyyy').format(_invoiceDate)),
                            _previewMeta(
                                'Payment:', 'Not recorded in the app'),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(thickness: 1.2),
                    const SizedBox(height: 12),

                    // Provider + Customer
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'PROVIDER DETAILS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A73E8),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _previewInfo(
                                  'Mistiri Partner: ${auth.name ?? "Not provided"}'),
                              _previewInfo(
                                  'ID: ${auth.userId ?? "Not provided"}'),
                              _previewInfo(
                                  'Phone: ${auth.phoneNumber ?? "Not provided"}'),
                              _previewInfo(
                                  'Category: ${auth.categories.isNotEmpty ? auth.categories.join(", ") : "Not provided"}'),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 90,
                          color: Colors.grey.shade300,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CUSTOMER DETAILS',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1A73E8),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _previewInfo(
                                  'Customer: ${job?.customerName ?? "Not provided"}'),
                              _previewInfo(
                                  'Phone: ${job?.customerPhone.isNotEmpty == true ? job!.customerPhone : "Not provided"}'),
                              _previewInfo(
                                  'Location: ${job?.location.isNotEmpty == true ? job!.location : "Not provided"}'),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),
                    const Divider(thickness: 1.2),
                    const SizedBox(height: 12),

                    // Service table
                    const Text(
                      'SERVICE DETAILS & BREAKDOWN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A73E8),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Table header
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFF1A3A6E),
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 8),
                      child: const Row(
                        children: [
                          SizedBox(
                              width: 28,
                              child: Text('SL',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                          Expanded(
                              flex: 5,
                              child: Text('DESCRIPTION',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                          SizedBox(
                              width: 60,
                              child: Text('RATE (₹)',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                          SizedBox(
                              width: 36,
                              child: Text('QTY',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                          SizedBox(
                              width: 65,
                              child: Text('AMOUNT (₹)',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),

                    // Table rows
                    ...List.generate(_items.length, (i) {
                      final desc =
                          (_items[i]['description'] as TextEditingController)
                              .text
                              .trim();
                      if (desc.isEmpty) return const SizedBox.shrink();
                      final rate =
                          double.tryParse(_items[i]['rate'].text) ?? 0;
                      final qty =
                          double.tryParse(_items[i]['quantity'].text) ?? 0;
                      final amount = rate * qty;
                      final isEven = i % 2 == 1;
                      return Container(
                        color: isEven
                            ? const Color(0xFFF0F4FA)
                            : Colors.white,
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                                width: 28,
                                child: Text('${i + 1}',
                                    style: const TextStyle(fontSize: 12))),
                            Expanded(
                              flex: 5,
                              child: Text(desc,
                                  style: const TextStyle(fontSize: 12)),
                            ),
                            SizedBox(
                                width: 60,
                                child: Text(rate.toStringAsFixed(2),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 36,
                                child: Text(qty.toStringAsFixed(0),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12))),
                            SizedBox(
                                width: 65,
                                child: Text(amount.toStringAsFixed(2),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(fontSize: 12))),
                          ],
                        ),
                      );
                    }),

                    const SizedBox(height: 16),

                    // Totals box (right aligned)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        width: 220,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Column(
                          children: [
                            _previewTotalRow('Subtotal:', _subtotal),
                            _previewTotalRow('Discount:', -_discount,
                                isNegative: true),
                            _previewTotalRow(
                                'Platform / Tax Fee:', _platformFee),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              decoration: const BoxDecoration(
                                color: Color(0xFF1A3A6E),
                                borderRadius: BorderRadius.vertical(
                                    bottom: Radius.circular(5)),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'GRAND TOTAL:',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    '₹${_grandTotal.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                'Payment is not recorded by the app',
                                style: TextStyle(
                                    fontSize: 11, color: Colors.grey.shade600),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Work photo in preview
                    if (_workPhotoPath != null) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'WORK PHOTO',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A73E8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(_workPhotoPath!),
                          height: 120,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 12),

                    // Thank you
                    const Text(
                      'Thank you for choosing Mistiri Partner services!',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Payment and receipt tracking are not available in the app.',
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),

                    const SizedBox(height: 24),

                    // Signature
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Spacer(),
                        // Signature
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              width: 120,
                              height: 1,
                              color: Colors.black54,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              auth.name ?? 'Not provided',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                            Text(
                              'Authorized signature',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Bottom blue bar
              Container(
                width: double.infinity,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF1A73E8),
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _showPreview = false),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : () => _completeAndSave(),
                  icon: const Icon(Icons.check),
                  label: const Text('Complete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────── helpers ─────────
  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _metaRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ),
          Text(value,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: valueColor)),
        ],
      ),
    );
  }

  Widget _infoText(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _totalRow(String label, double amount) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 14)),
        Text('₹${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _previewMeta(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          const SizedBox(width: 6),
          Text(value,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: valueColor)),
        ],
      ),
    );
  }

  Widget _previewInfo(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Text(text, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _previewTotalRow(String label, double amount,
      {bool isNegative = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          Text(
            '${isNegative && amount != 0 ? "-" : ""}₹${amount.abs().toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isNegative ? Colors.red.shade600 : null,
            ),
          ),
        ],
      ),
    );
  }
}
