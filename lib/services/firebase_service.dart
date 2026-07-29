import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/expense_model.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ─── Auth ─────────────────────────────────────────────────────────────────────

  User? get currentUser => _auth.currentUser;
  Stream<User?> get userStream => _auth.authStateChanges();
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signInWithEmailAndPassword(
      String email, String password) async {
    return await _auth.signInWithEmailAndPassword(
        email: email, password: password);
  }

  Future<UserCredential> createUserWithEmailAndPassword(
      String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
  }

  Future<UserCredential?> signInWithGoogle(AuthCredential credential) async {
    try {
      return await _auth.signInWithCredential(credential);
    } catch (e) {
      return null;
    }
  }

  Future<void> updateDisplayName(String name) async {
    await _auth.currentUser?.updateDisplayName(name);
    await _auth.currentUser?.reload();
  }

  // NEW: update photo URL
  Future<void> updatePhotoURL(String url) async {
    await _auth.currentUser?.updatePhotoURL(url);
    await _auth.currentUser?.reload();
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // NEW: re-authenticate then delete account + all Firestore data
  Future<void> deleteAccount(String password) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No user logged in');

    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: password,
    );
    await user.reauthenticateWithCredential(credential);
    await _deleteAllUserData(user.uid);
    await user.delete();
  }

  Future<void> _deleteAllUserData(String uid) async {
    // Delete all transactions
    final txSnap =
        await _transactionsRef.where('userId', isEqualTo: uid).get();
    for (final doc in txSnap.docs) {
      await doc.reference.delete();
    }
    // Delete all budgets
    final budgetSnap =
        await _budgetsRef.where('userId', isEqualTo: uid).get();
    for (final doc in budgetSnap.docs) {
      await doc.reference.delete();
    }
  }

  // ─── Transactions ─────────────────────────────────────────────────────────────

  CollectionReference get _transactionsRef =>
      _firestore.collection('transactions');

  Future<void> addTransaction(String uid, ExpenseModel expense) async {
    final data = Map<String, dynamic>.from(expense.toMap());
    data['userId'] = uid;
    await _transactionsRef.add(data);
  }

  Future<void> updateTransaction(String uid, ExpenseModel expense) async {
    if (expense.id == null) return;
    final data = Map<String, dynamic>.from(expense.toMap());
    data['userId'] = uid;
    await _transactionsRef.doc(expense.id).update(data);
  }

  Future<void> deleteTransaction(String uid, String id) async {
    await _transactionsRef.doc(id).delete();
  }

  Stream<List<ExpenseModel>> getTransactions(String uid) {
    return _transactionsRef
        .where('userId', isEqualTo: uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ExpenseModel.fromMap(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  Stream<List<ExpenseModel>> getTransactionsStream(String userId) =>
      getTransactions(userId);

  Future<List<ExpenseModel>> getTransactionsList(String userId) async {
    final snapshot = await _transactionsRef
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .get();
    return snapshot.docs
        .map((doc) => ExpenseModel.fromMap(
            doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  // ─── Budgets ──────────────────────────────────────────────────────────────────

  CollectionReference get _budgetsRef => _firestore.collection('budgets');

  Stream<Map<String, double>> getBudgets(String uid) {
    return _budgetsRef
        .where('userId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final Map<String, double> budgetMap = {};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final category = data['category'] as String? ?? '';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        if (category.isNotEmpty) budgetMap[category] = amount;
      }
      return budgetMap;
    });
  }

  Stream<Map<String, double>> getBudgetsStream(String userId) =>
      getBudgets(userId);

  Future<void> setCategoryBudget(
      String uid, String category, double amount) async {
    final docId = '${uid}_$category';
    await _budgetsRef.doc(docId).set({
      'userId': uid,
      'category': category,
      'amount': amount,
      'lastUpdated': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> deleteBudget(String uid, String category) async {
    final docId = '${uid}_$category';
    await _budgetsRef.doc(docId).delete();
  }
}

