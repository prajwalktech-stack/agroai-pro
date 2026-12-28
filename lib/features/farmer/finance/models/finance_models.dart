import 'package:cloud_firestore/cloud_firestore.dart';

/// Loan application model
class LoanApplication {
  final String id;
  final String userId;
  final String farmerName;
  final String loanType;
  final double amount;
  final double interestRate;
  final int tenureMonths;
  final String purpose;
  final double landArea;
  final String cropType;
  final LoanStatus status;
  final DateTime appliedDate;
  final DateTime? approvedDate;
  final String? rejectionReason;
  final List<String> documents;
  final double? emiAmount;
  final double? totalPayable;

  LoanApplication({
    required this.id,
    required this.userId,
    required this.farmerName,
    required this.loanType,
    required this.amount,
    required this.interestRate,
    required this.tenureMonths,
    required this.purpose,
    required this.landArea,
    required this.cropType,
    required this.status,
    required this.appliedDate,
    this.approvedDate,
    this.rejectionReason,
    required this.documents,
    this.emiAmount,
    this.totalPayable,
  });

  factory LoanApplication.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LoanApplication(
      id: doc.id,
      userId: data['userId'] ?? '',
      farmerName: data['farmerName'] ?? '',
      loanType: data['loanType'] ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      interestRate: (data['interestRate'] as num?)?.toDouble() ?? 0.0,
      tenureMonths: data['tenureMonths'] ?? 0,
      purpose: data['purpose'] ?? '',
      landArea: (data['landArea'] as num?)?.toDouble() ?? 0.0,
      cropType: data['cropType'] ?? '',
      status: LoanStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => LoanStatus.pending,
      ),
      appliedDate: (data['appliedDate'] as Timestamp).toDate(),
      approvedDate: data['approvedDate'] != null
          ? (data['approvedDate'] as Timestamp).toDate()
          : null,
      rejectionReason: data['rejectionReason'],
      documents: List<String>.from(data['documents'] ?? []),
      emiAmount: (data['emiAmount'] as num?)?.toDouble(),
      totalPayable: (data['totalPayable'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'farmerName': farmerName,
      'loanType': loanType,
      'amount': amount,
      'interestRate': interestRate,
      'tenureMonths': tenureMonths,
      'purpose': purpose,
      'landArea': landArea,
      'cropType': cropType,
      'status': status.name,
      'appliedDate': Timestamp.fromDate(appliedDate),
      'approvedDate': approvedDate != null
          ? Timestamp.fromDate(approvedDate!)
          : null,
      'rejectionReason': rejectionReason,
      'documents': documents,
      'emiAmount': emiAmount,
      'totalPayable': totalPayable,
    };
  }
}

enum LoanStatus { pending, underReview, approved, rejected, disbursed }

/// Insurance policy model
class InsurancePolicy {
  final String id;
  final String userId;
  final String farmerName;
  final String policyType;
  final String policyNumber;
  final double sumInsured;
  final double premium;
  final DateTime startDate;
  final DateTime endDate;
  final PolicyStatus status;
  final String cropType;
  final double landArea;
  final List<String> coverageDetails;
  final DateTime? lastClaimDate;
  final int claimCount;

  InsurancePolicy({
    required this.id,
    required this.userId,
    required this.farmerName,
    required this.policyType,
    required this.policyNumber,
    required this.sumInsured,
    required this.premium,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.cropType,
    required this.landArea,
    required this.coverageDetails,
    this.lastClaimDate,
    required this.claimCount,
  });

  factory InsurancePolicy.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return InsurancePolicy(
      id: doc.id,
      userId: data['userId'] ?? '',
      farmerName: data['farmerName'] ?? '',
      policyType: data['policyType'] ?? '',
      policyNumber: data['policyNumber'] ?? '',
      sumInsured: (data['sumInsured'] as num?)?.toDouble() ?? 0.0,
      premium: (data['premium'] as num?)?.toDouble() ?? 0.0,
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      status: PolicyStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => PolicyStatus.active,
      ),
      cropType: data['cropType'] ?? '',
      landArea: (data['landArea'] as num?)?.toDouble() ?? 0.0,
      coverageDetails: List<String>.from(data['coverageDetails'] ?? []),
      lastClaimDate: data['lastClaimDate'] != null
          ? (data['lastClaimDate'] as Timestamp).toDate()
          : null,
      claimCount: data['claimCount'] ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'farmerName': farmerName,
      'policyType': policyType,
      'policyNumber': policyNumber,
      'sumInsured': sumInsured,
      'premium': premium,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status.name,
      'cropType': cropType,
      'landArea': landArea,
      'coverageDetails': coverageDetails,
      'lastClaimDate': lastClaimDate != null
          ? Timestamp.fromDate(lastClaimDate!)
          : null,
      'claimCount': claimCount,
    };
  }

  bool get isActive => status == PolicyStatus.active;
  bool get isExpiringSoon {
    final daysUntilExpiry = endDate.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 30 && daysUntilExpiry > 0;
  }
}

enum PolicyStatus { active, expired, cancelled, pending }

/// Insurance claim model
class InsuranceClaim {
  final String id;
  final String userId;
  final String policyId;
  final String claimNumber;
  final double claimAmount;
  final double? approvedAmount;
  final ClaimStatus status;
  final DateTime filedDate;
  final DateTime? approvedDate;
  final String lossType;
  final String description;
  final List<String> supportingDocuments;
  final String? rejectionReason;

  InsuranceClaim({
    required this.id,
    required this.userId,
    required this.policyId,
    required this.claimNumber,
    required this.claimAmount,
    this.approvedAmount,
    required this.status,
    required this.filedDate,
    this.approvedDate,
    required this.lossType,
    required this.description,
    required this.supportingDocuments,
    this.rejectionReason,
  });

  factory InsuranceClaim.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return InsuranceClaim(
      id: doc.id,
      userId: data['userId'] ?? '',
      policyId: data['policyId'] ?? '',
      claimNumber: data['claimNumber'] ?? '',
      claimAmount: (data['claimAmount'] as num?)?.toDouble() ?? 0.0,
      approvedAmount: (data['approvedAmount'] as num?)?.toDouble(),
      status: ClaimStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => ClaimStatus.submitted,
      ),
      filedDate: (data['filedDate'] as Timestamp).toDate(),
      approvedDate: data['approvedDate'] != null
          ? (data['approvedDate'] as Timestamp).toDate()
          : null,
      lossType: data['lossType'] ?? '',
      description: data['description'] ?? '',
      supportingDocuments: List<String>.from(data['supportingDocuments'] ?? []),
      rejectionReason: data['rejectionReason'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'policyId': policyId,
      'claimNumber': claimNumber,
      'claimAmount': claimAmount,
      'approvedAmount': approvedAmount,
      'status': status.name,
      'filedDate': Timestamp.fromDate(filedDate),
      'approvedDate': approvedDate != null
          ? Timestamp.fromDate(approvedDate!)
          : null,
      'lossType': lossType,
      'description': description,
      'supportingDocuments': supportingDocuments,
      'rejectionReason': rejectionReason,
    };
  }
}

enum ClaimStatus { submitted, underReview, approved, rejected, settled }

/// Government scheme model
class GovernmentScheme {
  final String id;
  final String name;
  final String description;
  final String state;
  final String category;
  final List<String> eligibilityCriteria;
  final List<String> benefits;
  final List<String> requiredDocuments;
  final String applicationProcess;
  final String? websiteUrl;
  final String? contactNumber;
  final DateTime? deadline;
  final bool isActive;

  GovernmentScheme({
    required this.id,
    required this.name,
    required this.description,
    required this.state,
    required this.category,
    required this.eligibilityCriteria,
    required this.benefits,
    required this.requiredDocuments,
    required this.applicationProcess,
    this.websiteUrl,
    this.contactNumber,
    this.deadline,
    required this.isActive,
  });

  factory GovernmentScheme.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GovernmentScheme(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      state: data['state'] ?? '',
      category: data['category'] ?? '',
      eligibilityCriteria: List<String>.from(data['eligibilityCriteria'] ?? []),
      benefits: List<String>.from(data['benefits'] ?? []),
      requiredDocuments: List<String>.from(data['requiredDocuments'] ?? []),
      applicationProcess: data['applicationProcess'] ?? '',
      websiteUrl: data['websiteUrl'],
      contactNumber: data['contactNumber'],
      deadline: data['deadline'] != null
          ? (data['deadline'] as Timestamp).toDate()
          : null,
      isActive: data['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'state': state,
      'category': category,
      'eligibilityCriteria': eligibilityCriteria,
      'benefits': benefits,
      'requiredDocuments': requiredDocuments,
      'applicationProcess': applicationProcess,
      'websiteUrl': websiteUrl,
      'contactNumber': contactNumber,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'isActive': isActive,
    };
  }
}

/// Market price model for commodities
class CommodityPrice {
  final String id;
  final String commodityName;
  final String market;
  final String state;
  final double minPrice;
  final double maxPrice;
  final double modalPrice;
  final DateTime date;
  final String unit;

  CommodityPrice({
    required this.id,
    required this.commodityName,
    required this.market,
    required this.state,
    required this.minPrice,
    required this.maxPrice,
    required this.modalPrice,
    required this.date,
    required this.unit,
  });

  factory CommodityPrice.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CommodityPrice(
      id: doc.id,
      commodityName: data['commodityName'] ?? '',
      market: data['market'] ?? '',
      state: data['state'] ?? '',
      minPrice: (data['minPrice'] as num?)?.toDouble() ?? 0.0,
      maxPrice: (data['maxPrice'] as num?)?.toDouble() ?? 0.0,
      modalPrice: (data['modalPrice'] as num?)?.toDouble() ?? 0.0,
      date: (data['date'] as Timestamp).toDate(),
      unit: data['unit'] ?? 'quintal',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'commodityName': commodityName,
      'market': market,
      'state': state,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'modalPrice': modalPrice,
      'date': Timestamp.fromDate(date),
      'unit': unit,
    };
  }
}
