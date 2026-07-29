import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'add_expense_screen.dart';
import 'profile_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    _DashboardTab(),
    StatsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.06)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart_rounded),
              label: 'Stats',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
        ),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}

// ─── Dashboard Tab ────────────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final user = provider.currentUser;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(context,
                      user?.displayName ?? 'User', user?.photoURL),
                  const SizedBox(height: 24),
                  _buildBalanceCard(provider),
                  const SizedBox(height: 20),
                  _buildQuickActions(context),
                  const SizedBox(height: 24),
                  _buildBudgetSection(context, provider),
                  const SizedBox(height: 24),
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // ── Transaction list / loading / empty ──────────────────────────────
          if (provider.isLoading)
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (provider.transactions.isEmpty)
            const SliverToBoxAdapter(
              child: SizedBox(height: 220, child: _EmptyState()),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final tx = provider.transactions[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _TransactionTile(
                      transaction: tx,
                      onEdit: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AddExpenseScreen(editModel: tx),
                        ),
                      ),
                      onDelete: () =>
                          _confirmDelete(context, provider, tx.id!),
                    ),
                  );
                },
                childCount: provider.transactions.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────────

  Widget _buildTopBar(
      BuildContext context, String name, String? photoUrl) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome 👋',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        // Tap avatar → go to ProfileScreen
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const ProfileScreen()),
          ),
          child: CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.primary.withOpacity(0.2),
            backgroundImage:
                (photoUrl != null && photoUrl.isNotEmpty)
                    ? NetworkImage(photoUrl)
                    : null,
            child: (photoUrl == null || photoUrl.isEmpty)
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  )
                : null,
          ),
        ),
      ],
    );
  }

  // ─── Balance Card ─────────────────────────────────────────────────────────────

  Widget _buildBalanceCard(ExpenseProvider provider) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.primaryDark,
            AppTheme.primary,
            AppTheme.accent
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Balance',
              style:
                  TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            AppFormatter.formatCurrency(provider.balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  label: 'Total Income',
                  amount: provider.totalIncome,
                  icon: Icons.arrow_upward_rounded,
                  color: const Color(0xFF6EE7B7),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  label: 'Total Expense',
                  amount: provider.totalExpense,
                  icon: Icons.arrow_downward_rounded,
                  color: const Color(0xFFFCA5A5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required String label,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 11)),
                Text(
                  AppFormatter.formatCurrency(amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Quick Actions ────────────────────────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _quickAction(context,
            label: 'Add Expense',
            icon: Icons.remove_circle_outline_rounded,
            color: AppTheme.expense,
            type: TransactionType.expense),
        const SizedBox(width: 12),
        _quickAction(context,
            label: 'Add Income',
            icon: Icons.add_circle_outline_rounded,
            color: AppTheme.income,
            type: TransactionType.income),
      ],
    );
  }

  Widget _quickAction(
    BuildContext context, {
    required String label,
    required IconData icon,
    required Color color,
    required TransactionType type,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(
                builder: (_) => const AddExpenseScreen())),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Budget Section ───────────────────────────────────────────────────────────

  Widget _buildBudgetSection(
      BuildContext context, ExpenseProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Monthly Budget Tracker',
                style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600)),
            GestureDetector(
              onTap: () =>
                  _showManageBudgetDialog(context, provider),
              child: const Text('Set Budget',
                  style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        provider.budgets.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'No budgets set yet. Tap "Set Budget" to create one.',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
              )
            : SizedBox(
                height: 105,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: provider.budgets.length,
                  itemBuilder: (context, index) {
                    final category =
                        provider.budgets.keys.elementAt(index);
                    final budgetAmount =
                        provider.budgets[category] ?? 0.0;
                    final currentExpense = provider
                        .getCategoryExpenseForCurrentMonth(category);
                    final progress =
                        provider.getBudgetProgress(category);
                    final status =
                        provider.getBudgetStatus(category);

                    Color progressColor = AppTheme.income;
                    if (status == 'Over Budget') {
                      progressColor = AppTheme.expense;
                    } else if (status == 'Warning') {
                      progressColor = Colors.amber;
                    }

                    return GestureDetector(
                      onLongPress: () => _showBudgetOptions(
                          context, provider, category, budgetAmount),
                      child: Container(
                        width: 170,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: status == 'Over Budget'
                                ? AppTheme.expense.withOpacity(0.3)
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(category,
                                      style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                      maxLines: 1,
                                      overflow:
                                          TextOverflow.ellipsis),
                                ),
                                Row(children: [
                                  if (status != 'Safe')
                                    Icon(
                                      status == 'Over Budget'
                                          ? Icons.error_outline
                                          : Icons
                                              .warning_amber_rounded,
                                      color: progressColor,
                                      size: 14,
                                    ),
                                  GestureDetector(
                                    onTap: () => _showBudgetOptions(
                                        context,
                                        provider,
                                        category,
                                        budgetAmount),
                                    child: const Padding(
                                      padding: EdgeInsets.only(
                                          left: 4),
                                      child: Icon(
                                          Icons.more_vert_rounded,
                                          color:
                                              AppTheme.textSecondary,
                                          size: 16),
                                    ),
                                  ),
                                ]),
                              ],
                            ),
                            Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppFormatter.formatCurrency(
                                          currentExpense),
                                      style: TextStyle(
                                          color: progressColor,
                                          fontSize: 11,
                                          fontWeight:
                                              FontWeight.bold),
                                    ),
                                    Text(
                                      '/ ${AppFormatter.formatCurrency(budgetAmount)}',
                                      style: const TextStyle(
                                          color:
                                              AppTheme.textSecondary,
                                          fontSize: 10),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.white
                                        .withOpacity(0.06),
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            progressColor),
                                    minHeight: 5,
                                  ),
                                ),
                              ],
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

  void _showBudgetOptions(BuildContext context,
      ExpenseProvider provider, String category, double currentAmount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('$category Budget',
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.edit_rounded,
                  color: AppTheme.primary),
              title: const Text('Edit Budget Amount',
                  style: TextStyle(color: AppTheme.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                _showManageBudgetDialog(context, provider,
                    initialCategory: category,
                    initialAmount: currentAmount);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_rounded,
                  color: AppTheme.expense),
              title: const Text('Delete Budget',
                  style: TextStyle(color: AppTheme.expense)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDeleteBudget(context, provider, category);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteBudget(BuildContext context,
      ExpenseProvider provider, String category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Delete $category budget?',
            style:
                const TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
            'Budget tracking data for this category will be removed.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(
                      color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await provider.removeBudget(category);
              if (context.mounted && !ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Failed to delete budget')));
              }
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.expense)),
          ),
        ],
      ),
    );
  }

  void _showManageBudgetDialog(
    BuildContext context,
    ExpenseProvider provider, {
    String? initialCategory,
    double? initialAmount,
  }) {
    final amountCtrl = TextEditingController(
        text: initialAmount != null
            ? initialAmount.toInt().toString()
            : '');
    String selectedCategory =
        initialCategory ?? expenseCategories.first;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          initialAmount != null ? 'Edit Budget' : 'Set Budget',
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (ctx, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Category:',
                  style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 12)),
              IgnorePointer(
                ignoring: initialCategory != null,
                child: DropdownButton<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.surface,
                  isExpanded: true,
                  style: TextStyle(
                      color: initialCategory != null
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary),
                  items: expenseCategories
                      .map((c) => DropdownMenuItem(
                          value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null)
                      setS(() => selectedCategory = v);
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType:
                    const TextInputType.numberWithOptions(
                        decimal: true),
                style: const TextStyle(
                    color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Monthly Budget Limit',
                  labelStyle: TextStyle(
                      color: AppTheme.textSecondary),
                  hintText: 'e.g. 5000',
                  hintStyle: TextStyle(color: Colors.white24),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(
                      color: AppTheme.textSecondary))),
          ElevatedButton(
            onPressed: () async {
              final amount =
                  double.tryParse(amountCtrl.text);
              if (amount != null && amount > 0) {
                Navigator.pop(ctx);
                final ok = await provider
                    .updateCategoryBudget(
                        selectedCategory, amount);
                if (context.mounted && !ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Failed to save budget')));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ─── Delete Transaction ───────────────────────────────────────────────────────

  void _confirmDelete(
      BuildContext context, ExpenseProvider provider, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Transaction?',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
            'This transaction will be permanently deleted.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(
                      color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteTransaction(id);
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.expense)),
          ),
        ],
      ),
    );
  }
}

// ─── Transaction Tile ─────────────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  final ExpenseModel transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == TransactionType.income;
    final color = isIncome ? AppTheme.income : AppTheme.expense;
    final catColor =
        categoryColors[transaction.category] ?? AppTheme.textSecondary;

    return Dismissible(
      key: Key(transaction.id ?? transaction.title),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.expense.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded,
                color: AppTheme.expense),
            SizedBox(height: 4),
            Text('Delete',
                style: TextStyle(
                    color: AppTheme.expense, fontSize: 11)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: Card(
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: catColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    categoryIcons[transaction.category] ??
                        Icons.category_rounded,
                    color: catColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.title,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: catColor.withOpacity(0.1),
                              borderRadius:
                                  BorderRadius.circular(6),
                            ),
                            child: Text(
                              transaction.category,
                              style: TextStyle(
                                  color: catColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppFormatter.formatDate(
                                transaction.date),
                            style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? "+" : "-"}${AppFormatter.formatCurrency(transaction.amount)}',
                      style: TextStyle(
                          color: color,
                          fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Icon(Icons.edit_outlined,
                        size: 13,
                        color: AppTheme.textSecondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_rounded,
              size: 54, color: AppTheme.textSecondary),
          SizedBox(height: 12),
          Text(
            'No transactions yet',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 4),
          Text(
            'Tap the + button to add your first transaction',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/*working code 100%
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense_model.dart';
import '../providers/expense_provider.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import 'add_expense_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _pages = const [
    _DashboardTab(),
    StatsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.06)),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (i) => setState(() => _currentIndex = i),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart_outlined),
              activeIcon: Icon(Icons.bar_chart_rounded),
              label: 'Stats',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
        ),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }
}

// ─── Dashboard Tab ────────────────────────────────────────────────────────────

class _DashboardTab extends StatelessWidget {
  const _DashboardTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final user = provider.currentUser;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTopBar(context,
                      user?.displayName ?? 'User', user?.photoURL, provider),
                  const SizedBox(height: 24),
                  _buildBalanceCard(provider),
                  const SizedBox(height: 20),
                  _buildQuickActions(context),
                  const SizedBox(height: 24),
                  _buildBudgetSection(context, provider),
                  const SizedBox(height: 24),
                  const Text(
                    'Recent Transactions',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // ── Transaction list / loading / empty ──────────────────────────────
          if (provider.isLoading)
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (provider.transactions.isEmpty)
            // FIX: SliverToBoxAdapter + fixed height instead of SliverFillRemaining
            // to prevent RenderFlex overflow on short screens
            const SliverToBoxAdapter(
              child: SizedBox(
                height: 220,
                child: _EmptyState(),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final tx = provider.transactions[index];
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: _TransactionTile(
                      transaction: tx,
                      onEdit: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddExpenseScreen(editModel: tx),
                        ),
                      ),
                      onDelete: () =>
                          _confirmDelete(context, provider, tx.id!),
                    ),
                  );
                },
                childCount: provider.transactions.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  // ─── Top Bar ──────────────────────────────────────────────────────────────────

  Widget _buildTopBar(BuildContext context, String name, String? photoUrl,
      ExpenseProvider provider) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Welcome 👋',
                style:
                    TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => _showProfileSheet(context, provider),
          child: _buildAvatar(name, photoUrl, radius: 22),
        ),
      ],
    );
  }

  // ─── Reusable avatar ──────────────────────────────────────────────────────────

  Widget _buildAvatar(String name, String? photoUrl,
      {double radius = 36}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.primary.withOpacity(0.2),
      backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
          ? NetworkImage(photoUrl)
          : null,
      child: (photoUrl == null || photoUrl.isEmpty)
          ? Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: TextStyle(
                color: AppTheme.primary,
                fontWeight: FontWeight.w700,
                fontSize: radius * 0.75,
              ),
            )
          : null,
    );
  }

  // ─── Profile Bottom Sheet ─────────────────────────────────────────────────────

  void _showProfileSheet(BuildContext context, ExpenseProvider provider) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _ProfileSheet(provider: provider),
    );
  }

  // ─── Balance Card ─────────────────────────────────────────────────────────────

  Widget _buildBalanceCard(ExpenseProvider provider) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary, AppTheme.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Total Balance',
              style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            AppFormatter.formatCurrency(provider.balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  label: 'Total Income',
                  amount: provider.totalIncome,
                  icon: Icons.arrow_upward_rounded,
                  color: const Color(0xFF6EE7B7),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _miniStat(
                  label: 'Total Expense',
                  amount: provider.totalExpense,
                  icon: Icons.arrow_downward_rounded,
                  color: const Color(0xFFFCA5A5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required String label,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 11)),
                Text(
                  AppFormatter.formatCurrency(amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Quick Actions ────────────────────────────────────────────────────────────

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        _quickAction(context,
            label: 'Add Expense',
            icon: Icons.remove_circle_outline_rounded,
            color: AppTheme.expense,
            type: TransactionType.expense),
        const SizedBox(width: 12),
        _quickAction(context,
            label: 'Add Income',
            icon: Icons.add_circle_outline_rounded,
            color: AppTheme.income,
            type: TransactionType.income),
      ],
    );
  }

  Widget _quickAction(BuildContext context,
      {required String label,
      required IconData icon,
      required Color color,
      required TransactionType type}) {
    return Expanded(
      child: GestureDetector(
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AddExpenseScreen())),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Budget Section ───────────────────────────────────────────────────────────

  Widget _buildBudgetSection(BuildContext context, ExpenseProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Monthly Budget Tracker',
                style: TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w600)),
            GestureDetector(
              onTap: () => _showManageBudgetDialog(context, provider),
              child: const Text('Set Budget',
                  style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        provider.budgets.isEmpty
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'No budgets set yet. Tap "Set Budget" to create one.',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13),
                ),
              )
            : SizedBox(
                height: 105,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: provider.budgets.length,
                  itemBuilder: (context, index) {
                    final category =
                        provider.budgets.keys.elementAt(index);
                    final budgetAmount =
                        provider.budgets[category] ?? 0.0;
                    final currentExpense =
                        provider.getCategoryExpenseForCurrentMonth(category);
                    final progress =
                        provider.getBudgetProgress(category);
                    final status = provider.getBudgetStatus(category);

                    Color progressColor = AppTheme.income;
                    if (status == 'Over Budget') {
                      progressColor = AppTheme.expense;
                    } else if (status == 'Warning') {
                      progressColor = Colors.amber;
                    }

                    return GestureDetector(
                      onLongPress: () => _showBudgetOptions(
                          context, provider, category, budgetAmount),
                      child: Container(
                        width: 170,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: status == 'Over Budget'
                                ? AppTheme.expense.withOpacity(0.3)
                                : Colors.transparent,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(category,
                                      style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis),
                                ),
                                Row(children: [
                                  if (status != 'Safe')
                                    Icon(
                                      status == 'Over Budget'
                                          ? Icons.error_outline
                                          : Icons.warning_amber_rounded,
                                      color: progressColor,
                                      size: 14,
                                    ),
                                  GestureDetector(
                                    onTap: () => _showBudgetOptions(
                                        context,
                                        provider,
                                        category,
                                        budgetAmount),
                                    child: const Padding(
                                      padding: EdgeInsets.only(left: 4),
                                      child: Icon(Icons.more_vert_rounded,
                                          color: AppTheme.textSecondary,
                                          size: 16),
                                    ),
                                  ),
                                ]),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      AppFormatter.formatCurrency(
                                          currentExpense),
                                      style: TextStyle(
                                          color: progressColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      '/ ${AppFormatter.formatCurrency(budgetAmount)}',
                                      style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 10),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor:
                                        Colors.white.withOpacity(0.06),
                                    valueColor:
                                        AlwaysStoppedAnimation<Color>(
                                            progressColor),
                                    minHeight: 5,
                                  ),
                                ),
                              ],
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

  void _showBudgetOptions(BuildContext context, ExpenseProvider provider,
      String category, double currentAmount) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Text('$category Budget',
                style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ListTile(
              leading:
                  const Icon(Icons.edit_rounded, color: AppTheme.primary),
              title: const Text('Edit Budget Amount',
                  style: TextStyle(color: AppTheme.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                _showManageBudgetDialog(context, provider,
                    initialCategory: category,
                    initialAmount: currentAmount);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_rounded,
                  color: AppTheme.expense),
              title: const Text('Delete Budget',
                  style: TextStyle(color: AppTheme.expense)),
              onTap: () {
                Navigator.pop(ctx);
                _confirmDeleteBudget(context, provider, category);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteBudget(BuildContext context,
      ExpenseProvider provider, String category) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('Delete $category budget?',
            style: const TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
            'Budget tracking data for this category will be removed.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final ok = await provider.removeBudget(category);
              if (context.mounted && !ok) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Failed to delete budget')));
              }
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.expense)),
          ),
        ],
      ),
    );
  }

  void _showManageBudgetDialog(BuildContext context, ExpenseProvider provider,
      {String? initialCategory, double? initialAmount}) {
    final amountCtrl = TextEditingController(
        text: initialAmount != null
            ? initialAmount.toInt().toString()
            : '');
    String selectedCategory =
        initialCategory ?? expenseCategories.first;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          initialAmount != null ? 'Edit Budget' : 'Set Budget',
          style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold),
        ),
        content: StatefulBuilder(
          builder: (ctx, setS) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Select Category:',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 12)),
              IgnorePointer(
                ignoring: initialCategory != null,
                child: DropdownButton<String>(
                  value: selectedCategory,
                  dropdownColor: AppTheme.surface,
                  isExpanded: true,
                  style: TextStyle(
                      color: initialCategory != null
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary),
                  items: expenseCategories
                      .map((c) => DropdownMenuItem(
                          value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => selectedCategory = v);
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                    decimal: true),
                style: const TextStyle(color: AppTheme.textPrimary),
                decoration: const InputDecoration(
                  labelText: 'Monthly Budget Limit',
                  labelStyle:
                      TextStyle(color: AppTheme.textSecondary),
                  hintText: 'e.g. 5000',
                  hintStyle: TextStyle(color: Colors.white24),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              if (amount != null && amount > 0) {
                Navigator.pop(ctx);
                final ok = await provider.updateCategoryBudget(
                    selectedCategory, amount);
                if (context.mounted && !ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Failed to save budget')));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ─── Delete Transaction ───────────────────────────────────────────────────────

  void _confirmDelete(
      BuildContext context, ExpenseProvider provider, String id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Transaction?',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
            'This transaction will be permanently deleted.',
            style: TextStyle(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary))),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await provider.deleteTransaction(id);
            },
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.expense)),
          ),
        ],
      ),
    );
  }
}

// ─── Profile Bottom Sheet (StatefulWidget) ────────────────────────────────────

class _ProfileSheet extends StatefulWidget {
  final ExpenseProvider provider;
  const _ProfileSheet({required this.provider});

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  bool _editingName = false;
  bool _savingName = false;
  bool _savingPhoto = false;
  late TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
        text: widget.provider.currentUser?.displayName ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  String get _name =>
      widget.provider.currentUser?.displayName ?? 'User';
  String? get _photoUrl =>
      widget.provider.currentUser?.photoURL;
  String? get _email =>
      widget.provider.currentUser?.email;

  // ── Save name ────────────────────────────────────────────────────────────────

  Future<void> _saveName() async {
    final newName = _nameCtrl.text.trim();
    if (newName.isEmpty) return;
    setState(() => _savingName = true);
    final ok = await widget.provider.updateDisplayName(newName);
    if (mounted) {
      setState(() {
        _savingName = false;
        _editingName = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? 'Name updated' : 'Failed to update name'),
        backgroundColor: ok ? AppTheme.income : AppTheme.expense,
      ));
    }
  }

  // ── Set photo via URL ─────────────────────────────────────────────────────────

  void _showPhotoUrlDialog() {
    final urlCtrl = TextEditingController(text: _photoUrl ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Set Profile Photo',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste a direct image URL (ending in .jpg / .png)',
              style:
                  TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlCtrl,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: const InputDecoration(
                labelText: 'Image URL',
                hintText: 'https://example.com/photo.jpg',
                labelStyle:
                    TextStyle(color: AppTheme.textSecondary),
                hintStyle: TextStyle(color: Colors.white24),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style:
                      TextStyle(color: AppTheme.textSecondary))),
          ElevatedButton(
            onPressed: () async {
              final url = urlCtrl.text.trim();
              Navigator.pop(ctx);
              if (url.isEmpty) return;
              setState(() => _savingPhoto = true);
              final ok = await widget.provider.updatePhotoURL(url);
              if (mounted) {
                setState(() => _savingPhoto = false);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      ok ? 'Photo updated' : 'Failed to update photo'),
                  backgroundColor:
                      ok ? AppTheme.income : AppTheme.expense,
                ));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Delete account ────────────────────────────────────────────────────────────

  void _showDeleteAccountDialog() {
    final passCtrl = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Delete Account',
              style: TextStyle(color: AppTheme.expense)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will permanently delete your account and ALL your data. This cannot be undone.',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                style:
                    const TextStyle(color: AppTheme.textPrimary),
                decoration: InputDecoration(
                  labelText: 'Confirm Password',
                  labelStyle: const TextStyle(
                      color: AppTheme.textSecondary),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppTheme.textSecondary,
                    ),
                    onPressed: () => setS(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(
                        color: AppTheme.textSecondary))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.expense),
              onPressed: () async {
                final pass = passCtrl.text;
                if (pass.isEmpty) return;
                Navigator.pop(ctx);  // close dialog
                Navigator.pop(context); // close sheet
                final ok =
                    await widget.provider.deleteAccount(pass);
                if (!ok && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(widget.provider.errorMessage ??
                          'Failed to delete account'),
                      backgroundColor: AppTheme.expense,
                    ),
                  );
                }
              },
              child: const Text('Delete Account'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Handle bar ──────────────────────────────────────────────────────
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.textSecondary.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // ── Avatar + camera button ──────────────────────────────────────────
          Stack(
            children: [
              _savingPhoto
                  ? Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                          child: CircularProgressIndicator()),
                    )
                  : CircleAvatar(
                      radius: 36,
                      backgroundColor:
                          AppTheme.primary.withOpacity(0.2),
                      backgroundImage: (_photoUrl != null &&
                              _photoUrl!.isNotEmpty)
                          ? NetworkImage(_photoUrl!)
                          : null,
                      child: (_photoUrl == null || _photoUrl!.isEmpty)
                          ? Text(
                              _name.isNotEmpty
                                  ? _name[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: AppTheme.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 28,
                              ),
                            )
                          : null,
                    ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _showPhotoUrlDialog,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.surface, width: 2),
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Name row ────────────────────────────────────────────────────────
          _editingName
              ? Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameCtrl,
                        autofocus: true,
                        style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          border: UnderlineInputBorder(),
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _savingName
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2))
                        : IconButton(
                            icon: const Icon(Icons.check_rounded,
                                color: AppTheme.income),
                            onPressed: _saveName,
                          ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: AppTheme.textSecondary),
                      onPressed: () => setState(() {
                        _editingName = false;
                        _nameCtrl.text = _name;
                      }),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _name,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () =>
                          setState(() => _editingName = true),
                      child: const Icon(Icons.edit_rounded,
                          size: 16, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
          const SizedBox(height: 4),

          // ── Email ────────────────────────────────────────────────────────────
          Text(
            _email ?? '',
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 8),

          // ── Options ──────────────────────────────────────────────────────────
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.lock_outline_rounded,
                  color: AppTheme.primary, size: 18),
            ),
            title: const Text('Change Password',
                style: TextStyle(color: AppTheme.textPrimary)),
            subtitle: const Text('Reset via email link',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppTheme.textSecondary),
            onTap: () async {
              final email = _email;
              if (email == null) return;
              final ok =
                  await widget.provider.resetPassword(email);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(ok
                      ? 'Password reset email sent'
                      : 'Failed to send reset email'),
                  backgroundColor:
                      ok ? AppTheme.income : AppTheme.expense,
                ));
              }
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.expense.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.logout_rounded,
                  color: AppTheme.expense, size: 18),
            ),
            title: const Text('Logout',
                style: TextStyle(color: AppTheme.expense)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppTheme.textSecondary),
            onTap: () async {
              Navigator.pop(context);
              await widget.provider.signOut();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete_forever_rounded,
                  color: Colors.red, size: 18),
            ),
            title: const Text('Delete Account',
                style: TextStyle(color: Colors.red)),
            subtitle: const Text('Permanently remove all data',
                style: TextStyle(
                    color: AppTheme.textSecondary, fontSize: 12)),
            trailing: const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppTheme.textSecondary),
            onTap: _showDeleteAccountDialog,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─── Transaction Tile ─────────────────────────────────────────────────────────

class _TransactionTile extends StatelessWidget {
  final ExpenseModel transaction;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TransactionTile({
    required this.transaction,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == TransactionType.income;
    final color = isIncome ? AppTheme.income : AppTheme.expense;
    final catColor =
        categoryColors[transaction.category] ?? AppTheme.textSecondary;

    return Dismissible(
      key: Key(transaction.id ?? transaction.title),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.expense.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, color: AppTheme.expense),
            SizedBox(height: 4),
            Text('Delete',
                style:
                    TextStyle(color: AppTheme.expense, fontSize: 11)),
          ],
        ),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: Card(
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: catColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    categoryIcons[transaction.category] ??
                        Icons.category_rounded,
                    color: catColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.title,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: catColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              transaction.category,
                              style: TextStyle(
                                  color: catColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            AppFormatter.formatDate(transaction.date),
                            style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${isIncome ? "+" : "-"}${AppFormatter.formatCurrency(transaction.amount)}',
                      style: TextStyle(
                          color: color,
                          fontSize: 15,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const Icon(Icons.edit_outlined,
                        size: 13, color: AppTheme.textSecondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,   // FIX: min instead of max
        children: [
          Icon(Icons.receipt_long_rounded,
              size: 54, color: AppTheme.textSecondary),
          SizedBox(height: 12),
          Text(
            'No transactions yet',
            style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 4),
          Text(
            'Tap the + button to add your first transaction',
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
*/
