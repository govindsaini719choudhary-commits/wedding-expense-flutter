import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WeddingExpenseApp());
}

class WeddingExpenseApp extends StatelessWidget {
  const WeddingExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wedding Expense Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF13151B),
        cardColor: const Color(0xFF1C1F28),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE5C158),
          secondary: Color(0xFF28C76F),
          surface: Color(0xFF1C1F28),
          error: Color(0xFFEA5455),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF13151B),
          elevation: 0,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class PaymentEntry {
  final String id;
  final double amount;
  final String date;
  final String note;

  PaymentEntry({
    required this.id,
    required this.amount,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'date': date,
        'note': note,
      };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) => PaymentEntry(
        id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
        date: json['date']?.toString() ?? '',
        note: json['note']?.toString() ?? '',
      );
}

class VendorBooking {
  final String id;
  final String name;
  final String category;
  final String phone;
  final double bookedAmount;
  final String notes;
  final List<PaymentEntry> payments;

  VendorBooking({
    required this.id,
    required this.name,
    required this.category,
    this.phone = '',
    required this.bookedAmount,
    this.notes = '',
    this.payments = const [],
  });

  double get paidAmount =>
      payments.fold(0.0, (sum, item) => sum + item.amount);

  double get pendingAmount =>
      (bookedAmount - paidAmount) > 0 ? (bookedAmount - paidAmount) : 0.0;

  int get paidPercent => bookedAmount <= 0
      ? 100
      : ((paidAmount / bookedAmount) * 100).round().clamp(0, 100);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'phone': phone,
        'bookedAmount': bookedAmount,
        'notes': notes,
        'payments': payments.map((p) => p.toJson()).toList(),
      };

  factory VendorBooking.fromJson(Map<String, dynamic> json) => VendorBooking(
        id: json['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        name: json['name']?.toString() ?? '',
        category: json['category']?.toString() ?? 'Other',
        phone: json['phone']?.toString() ?? '',
        bookedAmount: (json['bookedAmount'] as num?)?.toDouble() ?? 0.0,
        notes: json['notes']?.toString() ?? '',
        payments: (json['payments'] as List<dynamic>? ?? [])
            .map((e) => PaymentEntry.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _storageKey = 'wedding_expense_flutter_v1';
  final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  String _weddingSubtitle = 'February 2027 · Track every booking, payment and final expense';
  List<VendorBooking> _vendors = [];
  bool _isLoading = true;

  final List<String> _defaultCategories = [
    'Venue & Catering',
    'Decoration & Tent',
    'Photography & Video',
    'Pandit & Rituals',
    'Jewellery & Clothes',
    'Makeup & Mehendi',
    'Travel & Stay',
    'Music & DJ',
    'Gifts & Cards',
    'Custom...',
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
          _weddingSubtitle = decoded['subtitle']?.toString() ?? _weddingSubtitle;
          _vendors = (decoded['vendors'] as List<dynamic>? ?? [])
              .map((e) => VendorBooking.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          _isLoading = false;
        });
        return;
      } catch (_) {}
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    final payload = jsonEncode({
      'subtitle': _weddingSubtitle,
      'vendors': _vendors.map((v) => v.toJson()).toList(),
    });
    await prefs.setString(_storageKey, payload);
  }

  double get _totalBooked =>
      _vendors.fold(0.0, (sum, v) => sum + v.bookedAmount);

  double get _totalPaid =>
      _vendors.fold(0.0, (sum, v) => sum + v.paidAmount);

  double get _totalPending =>
      _vendors.fold(0.0, (sum, v) => sum + v.pendingAmount);

  int get _totalTransactions =>
      _vendors.fold(0, (sum, v) => sum + v.payments.length);

  void _editSubtitleDialog() {
    final controller = TextEditingController(text: _weddingSubtitle);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1F28),
        title: const Text('Edit Wedding Note'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Subtitle / Wedding Month',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE5C158),
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              setState(() {
                _weddingSubtitle = controller.text.trim().isEmpty
                    ? _weddingSubtitle
                    : controller.text.trim();
              });
              _saveData();
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openVendorForm({VendorBooking? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final bookedCtrl = TextEditingController(
      text: existing != null ? existing.bookedAmount.toStringAsFixed(0) : '',
    );
    final initialAdvanceCtrl = TextEditingController();
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    String selectedCategory = _defaultCategories.first;
    final customCatCtrl = TextEditingController();

    if (existing != null) {
      if (_defaultCategories.contains(existing.category) &&
          existing.category != 'Custom...') {
        selectedCategory = existing.category;
      } else {
        selectedCategory = 'Custom...';
        customCatCtrl.text = existing.category;
      }
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1F28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 18,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  existing == null ? 'Add Vendor / Booking' : 'Edit Vendor',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Vendor Name *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  dropdownColor: const Color(0xFF252936),
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: _defaultCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setModalState(() => selectedCategory = val);
                    }
                  },
                ),
                if (selectedCategory == 'Custom...') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: customCatCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Custom Category Name (e.g. Halwaii)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: bookedCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Agreed / Booked Amount (₹) *',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (existing == null) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: initialAdvanceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Advance Paid Now (₹) — Optional',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Arrangements / Notes',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE5C158),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final booked = double.tryParse(bookedCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || booked <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please enter Vendor Name and Agreed Amount'),
                        ),
                      );
                      return;
                    }
                    final finalCategory = selectedCategory == 'Custom...'
                        ? (customCatCtrl.text.trim().isEmpty
                            ? 'Custom'
                            : customCatCtrl.text.trim())
                        : selectedCategory;

                    setState(() {
                      if (existing == null) {
                        final adv = double.tryParse(initialAdvanceCtrl.text.trim()) ?? 0;
                        final initialPayments = <PaymentEntry>[];
                        if (adv > 0) {
                          initialPayments.add(
                            PaymentEntry(
                              id: DateTime.now().millisecondsSinceEpoch.toString(),
                              amount: adv,
                              date: DateFormat('dd MMM yyyy').format(DateTime.now()),
                              note: 'Initial Advance',
                            ),
                          );
                        }
                        _vendors.add(
                          VendorBooking(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            name: name,
                            category: finalCategory,
                            phone: phoneCtrl.text.trim(),
                            bookedAmount: booked,
                            notes: notesCtrl.text.trim(),
                            payments: initialPayments,
                          ),
                        );
                      } else {
                        final idx = _vendors.indexWhere((v) => v.id == existing.id);
                        if (idx != -1) {
                          _vendors[idx] = VendorBooking(
                            id: existing.id,
                            name: name,
                            category: finalCategory,
                            phone: phoneCtrl.text.trim(),
                            bookedAmount: booked,
                            notes: notesCtrl.text.trim(),
                            payments: existing.payments,
                          );
                        }
                      }
                    });
                    _saveData();
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    existing == null ? 'Save Vendor' : 'Update Vendor',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteVendor(VendorBooking vendor) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1F28),
        title: const Text('Delete Vendor?'),
        content: Text(
          'Are you sure you want to delete "${vendor.name}" and all its payment records?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA5455),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              setState(() {
                _vendors.removeWhere((v) => v.id == vendor.id);
              });
              _saveData();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Deleted ${vendor.name}')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _openAddPaymentDialog(VendorBooking vendor) {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1C1F28),
          title: Text('Add Payment · ${vendor.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Amount Paid (₹)',
                  helperText: 'Pending: ${_inrFormat.format(vendor.pendingAmount)}',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    setDialogState(() => selectedDate = picked);
                  }
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Payment Date',
                    border: OutlineInputBorder(),
                  ),
                  child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Payment Note (UPI / Cash / Cheque)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF28C76F),
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amt <= 0) return;
                setState(() {
                  final idx = _vendors.indexWhere((v) => v.id == vendor.id);
                  if (idx != -1) {
                    final updatedPayments = List<PaymentEntry>.from(
                      _vendors[idx].payments,
                    )..add(
                        PaymentEntry(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          amount: amt,
                          date: DateFormat('dd MMM yyyy').format(selectedDate),
                          note: noteCtrl.text.trim(),
                        ),
                      );
                    _vendors[idx] = VendorBooking(
                      id: vendor.id,
                      name: vendor.name,
                      category: vendor.category,
                      phone: vendor.phone,
                      bookedAmount: vendor.bookedAmount,
                      notes: vendor.notes,
                      payments: updatedPayments,
                    );
                  }
                });
                _saveData();
                Navigator.pop(ctx);
              },
              child: const Text('Record Payment'),
            ),
          ],
        ),
      ),
    );
  }

  void _openPaymentHistorySheet(VendorBooking vendor) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1F28),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final currentVendor = _vendors.firstWhere(
            (v) => v.id == vendor.id,
            orElse: () => vendor,
          );
          return Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Payments · ${currentVendor.name}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (currentVendor.payments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No payments recorded yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                else
                  ...currentVendor.payments.map(
                    (p) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _inrFormat.format(p.amount),
                        style: const TextStyle(
                          color: Color(0xFF28C76F),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        '${p.date}${p.note.isNotEmpty ? " · ${p.note}" : ""}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Color(0xFFEA5455)),
                        onPressed: () {
                          setState(() {
                            final idx = _vendors.indexWhere((v) => v.id == vendor.id);
                            if (idx != -1) {
                              final updated = List<PaymentEntry>.from(
                                _vendors[idx].payments,
                              )..removeWhere((item) => item.id == p.id);
                              _vendors[idx] = VendorBooking(
                                id: currentVendor.id,
                                name: currentVendor.name,
                                category: currentVendor.category,
                                phone: currentVendor.phone,
                                bookedAmount: currentVendor.bookedAmount,
                                notes: currentVendor.notes,
                                payments: updated,
                              );
                            }
                          });
                          _saveData();
                          setSheetState(() {});
                        },
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openBackupRestoreDialog() {
    final currentJson = jsonEncode({
      'subtitle': _weddingSubtitle,
      'vendors': _vendors.map((v) => v.toJson()).toList(),
    });
    final pasteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1F28),
        title: const Text('Backup & Restore Data'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE5C158),
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.copy),
                label: const Text('Copy Backup JSON to Clipboard'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: currentJson));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Backup copied! Save it in Notes or WhatsApp.')),
                  );
                },
              ),
              const SizedBox(height: 16),
              const Text(
                'Restore from Backup JSON:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pasteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Paste backup JSON here...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              try {
                final decoded = jsonDecode(pasteCtrl.text.trim()) as Map<String, dynamic>;
                setState(() {
                  _weddingSubtitle = decoded['subtitle']?.toString() ?? _weddingSubtitle;
                  _vendors = (decoded['vendors'] as List<dynamic>? ?? [])
                      .map((e) => VendorBooking.fromJson(Map<String, dynamic>.from(e)))
                      .toList();
                });
                _saveData();
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Backup restored successfully!')),
                );
              } catch (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invalid backup JSON format')),
                );
              }
            },
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, String sub, Color valueColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1F28),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2B3040)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      const Text('💍 ', style: TextStyle(fontSize: 24)),
                      const Expanded(
                        child: Text(
                          'Wedding Expense Manager',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _editSubtitleDialog,
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF3A4052)),
                        ),
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _weddingSubtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Total booked / agreed',
                          _inrFormat.format(_totalBooked),
                          'Vendor commitments',
                          Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          'Total paid',
                          _inrFormat.format(_totalPaid),
                          'All recorded payments',
                          const Color(0xFF28C76F),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          'Pending to pay',
                          _inrFormat.format(_totalPending),
                          'Vendor balances only',
                          const Color(0xFFE5C158),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          'Payments recorded',
                          '$_totalTransactions',
                          'Individual transactions',
                          Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Vendors & bookings',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE5C158),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () => _openVendorForm(),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Add vendor',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_vendors.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1F28),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'No vendors added yet. Tap "+ Add vendor" to start tracking bookings.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  ..._vendors.map(
                    (vendor) => Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1F28),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF2B3040)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vendor.name,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF3A311D),
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            vendor.category,
                                            style: const TextStyle(
                                              color: Color(0xFFE5C158),
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                        if (vendor.phone.isNotEmpty)
                                          Text(
                                            vendor.phone,
                                            style: const TextStyle(
                                              color: Color(0xFF28C76F),
                                              fontSize: 13,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF252936),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${vendor.paidPercent}% paid',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          if (vendor.notes.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF151820),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                vendor.notes,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: () => _openPaymentHistorySheet(vendor),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF151820),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Booked', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                      Text(_inrFormat.format(vendor.bookedAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Paid', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                      Text(
                                        _inrFormat.format(vendor.paidAmount),
                                        style: const TextStyle(
                                          color: Color(0xFF28C76F),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Pending', style: TextStyle(color: Colors.grey, fontSize: 11)),
                                      Text(
                                        _inrFormat.format(vendor.pendingAmount),
                                        style: const TextStyle(
                                          color: Color(0xFFE5C158),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: vendor.paidPercent / 100,
                              minHeight: 5,
                              backgroundColor: const Color(0xFF2B3040),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE5C158)),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE5C158),
                                    foregroundColor: Colors.black,
                                  ),
                                  onPressed: () => _openAddPaymentDialog(vendor),
                                  child: const Text(
                                    '+ Payment',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _openVendorForm(existing: vendor),
                                  child: const Text('Edit'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFEA5455),
                                    side: const BorderSide(color: Color(0xFF5A2A2E)),
                                  ),
                                  onPressed: () => _confirmDeleteVendor(vendor),
                                  child: const Text('Delete'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _openBackupRestoreDialog,
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('Backup / Restore JSON'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
      ),
    );
  }
}
