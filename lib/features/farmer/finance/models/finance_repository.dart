import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'finance_models.dart';

/// Repository for finance and insurance real-time data
class FinanceRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FinanceRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  // Collection references
  CollectionReference? get _loansCollection {
    final userId = _currentUserId;
    if (userId == null) return null;
    return _firestore
        .collection('farmers')
        .doc(userId)
        .collection('loan_applications');
  }

  CollectionReference? get _policiesCollection {
    final userId = _currentUserId;
    if (userId == null) return null;
    return _firestore
        .collection('farmers')
        .doc(userId)
        .collection('insurance_policies');
  }

  CollectionReference? get _claimsCollection {
    final userId = _currentUserId;
    if (userId == null) return null;
    return _firestore
        .collection('farmers')
        .doc(userId)
        .collection('insurance_claims');
  }

  CollectionReference get _schemesCollection =>
      _firestore.collection('government_schemes');
  CollectionReference get _pricesCollection =>
      _firestore.collection('commodity_prices');

  // ==================== LOAN APPLICATIONS ====================

  /// Stream of user's loan applications
  Stream<List<LoanApplication>> getUserLoans() {
    final collection = _loansCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .orderBy('appliedDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => LoanApplication.fromFirestore(doc))
              .toList(),
        );
  }

  /// Apply for a new loan
  Future<String> applyForLoan(LoanApplication application) async {
    final collection = _loansCollection;
    if (collection == null) throw Exception('User not authenticated');

    final doc = await collection.add(application.toFirestore());
    return doc.id;
  }

  /// Get loan statistics
  Future<Map<String, dynamic>> getLoanStatistics() async {
    final collection = _loansCollection;
    if (collection == null) return {};

    final snapshot = await collection.get();

    int totalApplied = snapshot.docs.length;
    int approved = snapshot.docs
        .where((doc) => doc['status'] == LoanStatus.approved.name)
        .length;
    int pending = snapshot.docs
        .where((doc) => doc['status'] == LoanStatus.pending.name)
        .length;
    double totalAmount = snapshot.docs.fold(
      0.0,
      (total, doc) => total + ((doc['amount'] as num?)?.toDouble() ?? 0),
    );

    return {
      'totalApplied': totalApplied,
      'approved': approved,
      'pending': pending,
      'rejected': totalApplied - approved - pending,
      'totalAmount': totalAmount,
    };
  }

  // ==================== INSURANCE POLICIES ====================

  /// Stream of user's insurance policies
  Stream<List<InsurancePolicy>> getUserPolicies() {
    final collection = _policiesCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .orderBy('startDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InsurancePolicy.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get active policies
  Stream<List<InsurancePolicy>> getActivePolicies() {
    final collection = _policiesCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .where('status', isEqualTo: PolicyStatus.active.name)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InsurancePolicy.fromFirestore(doc))
              .toList(),
        );
  }

  /// Purchase insurance policy
  Future<String> purchasePolicy(InsurancePolicy policy) async {
    final collection = _policiesCollection;
    if (collection == null) throw Exception('User not authenticated');

    final doc = await collection.add(policy.toFirestore());
    return doc.id;
  }

  // ==================== INSURANCE CLAIMS ====================

  /// Stream of user's insurance claims
  Stream<List<InsuranceClaim>> getUserClaims() {
    final collection = _claimsCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .orderBy('filedDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InsuranceClaim.fromFirestore(doc))
              .toList(),
        );
  }

  /// File insurance claim
  Future<String> fileClaim(InsuranceClaim claim) async {
    final collection = _claimsCollection;
    if (collection == null) throw Exception('User not authenticated');

    final doc = await collection.add(claim.toFirestore());
    return doc.id;
  }

  /// Get claims for a specific policy
  Stream<List<InsuranceClaim>> getClaimsByPolicy(String policyId) {
    final collection = _claimsCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .where('policyId', isEqualTo: policyId)
        .orderBy('filedDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InsuranceClaim.fromFirestore(doc))
              .toList(),
        );
  }

  // ==================== GOVERNMENT SCHEMES ====================

  /// Stream of government schemes by state
  Stream<List<GovernmentScheme>> getSchemesByState(String state) {
    return _schemesCollection
        .where('state', isEqualTo: state)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GovernmentScheme.fromFirestore(doc))
              .toList(),
        );
  }

  /// Search schemes by category
  Stream<List<GovernmentScheme>> getSchemesByCategory(String category) {
    return _schemesCollection
        .where('category', isEqualTo: category)
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GovernmentScheme.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get all active schemes
  Stream<List<GovernmentScheme>> getAllActiveSchemes() {
    return _schemesCollection
        .where('isActive', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => GovernmentScheme.fromFirestore(doc))
              .toList(),
        );
  }

  // ==================== COMMODITY PRICES ====================

  /// Get latest commodity prices by state
  Stream<List<CommodityPrice>> getCommodityPrices({
    required String state,
    String? commodityName,
  }) {
    Query query = _pricesCollection.where('state', isEqualTo: state);

    if (commodityName != null && commodityName.isNotEmpty) {
      query = query.where('commodityName', isEqualTo: commodityName);
    }

    return query
        .orderBy('date', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => CommodityPrice.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get price trend for a commodity
  Future<List<CommodityPrice>> getPriceTrend({
    required String commodityName,
    required String state,
    int days = 30,
  }) async {
    final startDate = DateTime.now().subtract(Duration(days: days));

    final snapshot = await _pricesCollection
        .where('commodityName', isEqualTo: commodityName)
        .where('state', isEqualTo: state)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
        .orderBy('date', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => CommodityPrice.fromFirestore(doc))
        .toList();
  }

  // ==================== ANALYTICS ====================

  /// Get financial overview for dashboard
  Future<Map<String, dynamic>> getFinancialOverview() async {
    final userId = _currentUserId;
    if (userId == null) return {};

    // Get active policies count
    final policiesCollection = _policiesCollection;
    final claimsCollection = _claimsCollection;
    final loansCollection = _loansCollection;

    if (policiesCollection == null ||
        claimsCollection == null ||
        loansCollection == null) {
      return {};
    }

    final policiesSnapshot = await policiesCollection
        .where('status', isEqualTo: PolicyStatus.active.name)
        .get();

    // Get pending claims count
    final claimsSnapshot = await claimsCollection
        .where('status', isEqualTo: ClaimStatus.submitted.name)
        .get();

    // Get loan stats
    final loansSnapshot = await loansCollection.get();

    final activePolicies = policiesSnapshot.docs.length;
    final pendingClaims = claimsSnapshot.docs.length;
    final totalLoans = loansSnapshot.docs.length;
    final approvedLoans = loansSnapshot.docs
        .where((doc) => doc['status'] == LoanStatus.approved.name)
        .length;

    // Calculate total insured amount
    double totalInsured = policiesSnapshot.docs.fold(
      0.0,
      (total, doc) =>
          total +
          (((doc.data() as Map)['sumInsured'] as num?)?.toDouble() ?? 0.0),
    );

    // Calculate total premium
    double totalPremium = policiesSnapshot.docs.fold(
      0.0,
      (total, doc) =>
          total + (((doc.data() as Map)['premium'] as num?)?.toDouble() ?? 0.0),
    );

    return {
      'activePolicies': activePolicies,
      'pendingClaims': pendingClaims,
      'totalLoans': totalLoans,
      'approvedLoans': approvedLoans,
      'totalInsured': totalInsured,
      'totalPremium': totalPremium,
    };
  }

  // ==================== NOTIFICATIONS ====================

  /// Get expiring policies (within 30 days)
  Stream<List<InsurancePolicy>> getExpiringPolicies() {
    final collection = _policiesCollection;
    if (collection == null) return Stream.value([]);

    final now = DateTime.now();
    final thirtyDaysLater = now.add(const Duration(days: 30));

    return collection
        .where('status', isEqualTo: PolicyStatus.active.name)
        .where(
          'endDate',
          isLessThanOrEqualTo: Timestamp.fromDate(thirtyDaysLater),
        )
        .where('endDate', isGreaterThan: Timestamp.fromDate(now))
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => InsurancePolicy.fromFirestore(doc))
              .toList(),
        );
  }

  /// Get loans pending approval
  Stream<List<LoanApplication>> getPendingLoans() {
    final collection = _loansCollection;
    if (collection == null) return Stream.value([]);

    return collection
        .where('status', isEqualTo: LoanStatus.pending.name)
        .orderBy('appliedDate', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => LoanApplication.fromFirestore(doc))
              .toList(),
        );
  }
}
