import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense_model.dart';
import '../services/firebase_service.dart';

class ExpenseProvider extends ChangeNotifier {
  final FirebaseService _service = FirebaseService();

  List<ExpenseModel> _transactions = [];
  Map<String, double> _budgets = {};
  bool _isLoading = false;
  String? _errorMessage;
  User? _currentUser;

  StreamSubscription<List<ExpenseModel>>? _transactionSub;
  StreamSubscription<Map<String, double>>? _budgetSub;
  StreamSubscription<User?>? _authSub;

  // ─── Getters ──────────────────────────────────────────────────────────────────

  List<ExpenseModel> get transactions => _transactions;
  Map<String, double> get budgets => _budgets;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  List<ExpenseModel> get recentTransactions => _transactions.take(10).toList();

  // ─── Budget Calculations ──────────────────────────────────────────────────────

  double getCategoryExpenseForCurrentMonth(String category) {
    final now = DateTime.now();
    return _transactions.where((t) {
      return t.type == TransactionType.expense &&
          t.category == category &&
          t.date.year == now.year &&
          t.date.month == now.month;
    }).fold(0, (sum, t) => sum + t.amount);
  }

  double getBudgetProgress(String category) {
    final budget = _budgets[category] ?? 0.0;
    if (budget == 0.0) return 0.0;
    final expense = getCategoryExpenseForCurrentMonth(category);
    final progress = expense / budget;
    return progress > 1.0 ? 1.0 : progress;
  }

  String getBudgetStatus(String category) {
    final budget = _budgets[category] ?? 0.0;
    if (budget == 0.0) return 'No Budget';
    final expense = getCategoryExpenseForCurrentMonth(category);
    if (expense >= budget) return 'Over Budget';
    if (expense >= (budget * 0.8)) return 'Warning';
    return 'Safe';
  }

  // ─── Init ─────────────────────────────────────────────────────────────────────

  ExpenseProvider() {
    _authSub = _service.userStream.listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(User? user) {
    _currentUser = user;
    if (user != null) {
      _listenToTransactions(user.uid);
      _listenToBudgets(user.uid);
    } else {
      _transactionSub?.cancel();
      _budgetSub?.cancel();
      _transactions = [];
      _budgets = {};
    }
    notifyListeners();
  }

  void _listenToTransactions(String userId) {
    _transactionSub?.cancel();
    _setLoading(true);
    _transactionSub = _service.getTransactions(userId).listen((list) {
      _transactions = list;
      _setLoading(false);
      notifyListeners();
    }, onError: (e) {
      _errorMessage = e.toString();
      _setLoading(false);
    });
  }

  void _listenToBudgets(String userId) {
    _budgetSub?.cancel();
    _budgetSub = _service.getBudgets(userId).listen((map) {
      _budgets = map;
      notifyListeners();
    }, onError: (e) {
      _errorMessage = 'Failed to load budgets: $e';
    });
  }

  // ─── Auth Actions ─────────────────────────────────────────────────────────────

  Future<bool> signIn(String email, String password) async {
    try {
      _setLoading(true);
      await _service.signInWithEmailAndPassword(email, password);
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _parseAuthError(e.code);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signUp(String name, String email, String password) async {
    try {
      _setLoading(true);
      await _service.createUserWithEmailAndPassword(email, password);
      await _service.updateDisplayName(name);
      _errorMessage = null;
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _parseAuthError(e.code);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _service.signOut();
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _service.sendPasswordResetEmail(email);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _parseAuthError(e.code);
      return false;
    }
  }

  // ─── Profile Actions ──────────────────────────────────────────────────────────

  Future<bool> updateDisplayName(String name) async {
    try {
      await _service.updateDisplayName(name);
      await _currentUser?.reload();
      _currentUser = _service.currentUser;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update name';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePhotoURL(String url) async {
    try {
      await _service.updatePhotoURL(url);
      await _currentUser?.reload();
      _currentUser = _service.currentUser;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update photo';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAccount(String password) async {
    try {
      await _service.deleteAccount(password);
      return true;
    } on FirebaseAuthException catch (e) {
      _errorMessage = _parseAuthError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Failed to delete account';
      notifyListeners();
      return false;
    }
  }

  // ─── Transaction Actions ──────────────────────────────────────────────────────

  Future<bool> addTransaction(ExpenseModel expense) async {
    if (_currentUser == null) return false;
    try {
      await _service.addTransaction(_currentUser!.uid, expense);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to add transaction';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTransaction(ExpenseModel expense) async {
    if (_currentUser == null) return false;
    try {
      await _service.updateTransaction(_currentUser!.uid, expense);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update transaction';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTransaction(String id) async {
    if (_currentUser == null) return false;
    try {
      await _service.deleteTransaction(_currentUser!.uid, id);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete transaction';
      notifyListeners();
      return false;
    }
  }

  // ─── Budget Actions ───────────────────────────────────────────────────────────

  Future<bool> updateCategoryBudget(String category, double amount) async {
    if (_currentUser == null) return false;
    try {
      await _service.setCategoryBudget(_currentUser!.uid, category, amount);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to set budget';
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeBudget(String category) async {
    if (_currentUser == null) return false;
    try {
      await _service.deleteBudget(_currentUser!.uid, category);
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete budget';
      notifyListeners();
      return false;
    }
  }

  // ─── Filters ──────────────────────────────────────────────────────────────────

  List<ExpenseModel> getByDateRange(DateTime start, DateTime end) {
    return _transactions
        .where((t) =>
            t.date.isAfter(start.subtract(const Duration(days: 1))) &&
            t.date.isBefore(end.add(const Duration(days: 1))))
        .toList();
  }

  Map<String, double> getCategoryBreakdown(TransactionType type) {
    final filtered = _transactions.where((t) => t.type == type);
    final Map<String, double> breakdown = {};
    for (var t in filtered) {
      breakdown[t.category] = (breakdown[t.category] ?? 0) + t.amount;
    }
    return breakdown;
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────────

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _parseAuthError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'This email is already registered';
      case 'weak-password':
        return 'Password must be at least 6 characters';
      case 'invalid-email':
        return 'Invalid email address';
      case 'network-request-failed':
        return 'Check your internet connection';
      case 'requires-recent-login':
        return 'Please log in again before this action';
      default:
        return 'Something went wrong, please try again';
    }
  }

  @override
  void dispose() {
    _transactionSub?.cancel();
    _budgetSub?.cancel();
    _authSub?.cancel();
    super.dispose();
  }
} 
