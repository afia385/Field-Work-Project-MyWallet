import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../utils/app_theme.dart';

class AddExpenseScreen extends StatefulWidget {
  final ExpenseModel? editModel;

  const AddExpenseScreen({super.key, this.editModel});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  TransactionType _type = TransactionType.expense;
  String _category = expenseCategories.first;
  DateTime _date = DateTime.now();
  bool _isLoading = false;

  bool get _isEditing => widget.editModel != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final m = widget.editModel!;
      _titleCtrl.text = m.title;
      _amountCtrl.text = m.amount.toString();
      _noteCtrl.text = m.note ?? '';
      _type = m.type;
      _category = m.category;
      _date = m.date;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  List<String> get _categories =>
      _type == TransactionType.expense ? expenseCategories : incomeCategories;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<ExpenseProvider>();
    final user = provider.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    final model = ExpenseModel(
      id: _isEditing ? widget.editModel!.id : null,
      title: _titleCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text),
      type: _type,
      category: _category,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      date: _date,
      userId: user.uid,
    );

    bool success;
    if (_isEditing) {
      success = await provider.updateTransaction(model);
    } else {
      success = await provider.addTransaction(model);
    }

    setState(() => _isLoading = false);

    if (mounted) {
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Transaction updated' : 'Transaction added'),
            backgroundColor: AppTheme.income,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(provider.errorMessage ?? 'Something went wrong'),
            backgroundColor: AppTheme.expense,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'New Transaction'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        // Delete button shown only in edit mode
        actions: _isEditing
            ? [
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppTheme.expense),
                  tooltip: 'Delete',
                  onPressed: _confirmDelete,
                ),
              ]
            : null,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTypeToggle(),
              const SizedBox(height: 24),
              _buildAmountField(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _titleCtrl,
                label: 'Title',
                hint: 'e.g. Lunch',
                icon: Icons.title_rounded,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Please enter a title' : null,
              ),
              const SizedBox(height: 16),
              _buildCategoryPicker(),
              const SizedBox(height: 16),
              _buildDatePicker(),
              const SizedBox(height: 16),
              _buildTextField(
                controller: _noteCtrl,
                label: 'Note (optional)',
                hint: 'Add extra details here',
                icon: Icons.note_outlined,
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _submit,
                      icon: Icon(
                          _isEditing ? Icons.save_rounded : Icons.add_rounded),
                      label: Text(_isEditing ? 'Save Changes' : 'Add Transaction'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _type == TransactionType.income
                            ? AppTheme.income
                            : AppTheme.expense,
                      ),
                    ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Delete from edit screen ──────────────────────────────────────────────────

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Transaction?',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'This transaction will be permanently deleted.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // close dialog
              final provider = context.read<ExpenseProvider>();
              final success =
                  await provider.deleteTransaction(widget.editModel!.id!);
              if (mounted) {
                Navigator.pop(context); // close edit screen
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(success
                        ? 'Transaction deleted'
                        : provider.errorMessage ?? 'Failed to delete'),
                    backgroundColor:
                        success ? AppTheme.expense : Colors.grey,
                  ),
                );
              }
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.expense)),
          ),
        ],
      ),
    );
  }

  // ─── UI Builders ─────────────────────────────────────────────────────────────

  Widget _buildTypeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _typeButton(
              label: 'Expense',
              icon: Icons.arrow_downward_rounded,
              isSelected: _type == TransactionType.expense,
              color: AppTheme.expense,
              onTap: () {
                setState(() {
                  _type = TransactionType.expense;
                  _category = expenseCategories.first;
                });
              },
            ),
          ),
          Expanded(
            child: _typeButton(
              label: 'Income',
              icon: Icons.arrow_upward_rounded,
              isSelected: _type == TransactionType.income,
              color: AppTheme.income,
              onTap: () {
                setState(() {
                  _type = TransactionType.income;
                  _category = incomeCategories.first;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: color.withOpacity(0.4), width: 1)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 18,
                color: isSelected ? color : AppTheme.textSecondary),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : AppTheme.textSecondary,
                fontWeight:
                    isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmountField() {
    final color = _type == TransactionType.income
        ? AppTheme.income
        : AppTheme.expense;
    return TextFormField(
      controller: _amountCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: TextStyle(
          fontSize: 28, fontWeight: FontWeight.w700, color: color),
      decoration: InputDecoration(
        labelText: 'Amount',
        hintText: '0.00',
        prefixText: '৳ ',
        prefixStyle: TextStyle(
            fontSize: 28, fontWeight: FontWeight.w700, color: color),
        hintStyle: TextStyle(color: color.withOpacity(0.3)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: 1.5),
        ),
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Please enter an amount';
        if (double.tryParse(v) == null) return 'Enter a valid number';
        if (double.parse(v) <= 0) return 'Amount must be greater than zero';
        return null;
      },
    );
  }

  Widget _buildCategoryPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Category',
          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = _categories[index];
              final isSelected = cat == _category;
              final color =
                  categoryColors[cat] ?? AppTheme.textSecondary;
              return GestureDetector(
                onTap: () => setState(() => _category = cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withOpacity(0.15)
                        : AppTheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: isSelected
                          ? color
                          : Colors.white.withOpacity(0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        categoryIcons[cat] ?? Icons.category_rounded,
                        size: 14,
                        color: isSelected
                            ? color
                            : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        cat,
                        style: TextStyle(
                          color: isSelected
                              ? color
                              : AppTheme.textSecondary,
                          fontSize: 13,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDatePicker() {
    final formatted = '${_date.day}/${_date.month}/${_date.year}';
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border:
              Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                color: AppTheme.textSecondary, size: 20),
            const SizedBox(width: 12),
            Text(
              formatted,
              style: const TextStyle(
                  color: AppTheme.textPrimary, fontSize: 15),
            ),
            const Spacer(),
            const Icon(Icons.arrow_drop_down_rounded,
                color: AppTheme.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: AppTheme.textPrimary),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }
}

