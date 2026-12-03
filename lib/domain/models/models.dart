import 'package:intl/intl.dart';

enum Modality {
  academia,
  particular;

  String get label => switch (this) {
    Modality.academia => 'Academia',
    Modality.particular => 'Particular',
  };

  String get fullLabel => switch (this) {
    Modality.academia => 'Mi Academia',
    Modality.particular => 'Clases Particulares',
  };

  static Modality fromString(String value) {
    return value == 'particular' ? Modality.particular : Modality.academia;
  }
}

enum BillingType {
  pack,
  single;

  String get label => switch (this) {
    BillingType.pack => 'Mensualidad / Paquete',
    BillingType.single => 'Clase Suelta',
  };

  static BillingType fromString(String value) {
    return value == 'single' ? BillingType.single : BillingType.pack;
  }
}

enum ScholarshipType {
  fixedPrice,
  fixedDiscount,
  percent;

  String get label => switch (this) {
    ScholarshipType.fixedPrice => 'Tarifa pactada',
    ScholarshipType.fixedDiscount => 'Descuento COP',
    ScholarshipType.percent => 'Porcentaje %',
  };

  String get dbValue => switch (this) {
    ScholarshipType.fixedPrice => 'fixed_price',
    ScholarshipType.fixedDiscount => 'fixed_discount',
    ScholarshipType.percent => 'percent',
  };

  static ScholarshipType fromString(String value) {
    return switch (value) {
      'fixed_price' => ScholarshipType.fixedPrice,
      'fixed_discount' => ScholarshipType.fixedDiscount,
      _ => ScholarshipType.percent,
    };
  }
}

class ScholarshipCalculator {
  static double computeNetPrice({
    required double basePrice,
    required bool isScholarship,
    required ScholarshipType type,
    required double value,
  }) {
    final safeBase = basePrice.clamp(0.0, double.infinity).toDouble();
    if (!isScholarship || safeBase <= 0) {
      return safeBase.roundToDouble();
    }
    return switch (type) {
      ScholarshipType.fixedPrice => value.clamp(0.0, safeBase).roundToDouble(),
      ScholarshipType.fixedDiscount =>
        (safeBase - value).clamp(0.0, safeBase).roundToDouble(),
      ScholarshipType.percent =>
        (safeBase * (1.0 - value.clamp(0.0, 100.0) / 100.0)).roundToDouble(),
    };
  }

  static double computeEffectivePercent({
    required double basePrice,
    required double netPrice,
  }) {
    if (basePrice <= 0) return 0.0;
    final discount = (basePrice - netPrice).clamp(0.0, basePrice);
    final raw = (discount / basePrice) * 100.0;
    return (raw * 100).round() / 100.0;
  }

  static String formatPercent(double pct) {
    final safe = pct.clamp(0.0, 100.0);
    if ((safe - safe.roundToDouble()).abs() < 0.005) {
      return '${safe.round()}%';
    }
    final formatted = safe.toStringAsFixed(2).replaceFirst(
      RegExp(r'\.?0+$'),
      '',
    );
    return '$formatted%';
  }

  static double? parseDecimalInput(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }
}

enum AttendanceStatus {
  vista,
  canceladaSinAviso,
  canceladaConAviso,
  reprogramada;

  String get label => switch (this) {
    AttendanceStatus.vista => 'Vista (Dictada)',
    AttendanceStatus.canceladaSinAviso => 'Cancelada sin aviso',
    AttendanceStatus.canceladaConAviso => 'Cancelada con aviso',
    AttendanceStatus.reprogramada => 'Reprogramada',
  };

  String get shortLabel => switch (this) {
    AttendanceStatus.vista => 'Vista',
    AttendanceStatus.canceladaSinAviso => 'Sin aviso',
    AttendanceStatus.canceladaConAviso => 'Con aviso',
    AttendanceStatus.reprogramada => 'Reprogramada',
  };

  /// Regla acordada: "Vista" y "Cancelada sin aviso" descuentan clase por defecto.
  /// "Cancelada con aviso" y "Reprogramada" no descuentan por defecto.
  bool get defaultCountsAsTaken => switch (this) {
    AttendanceStatus.vista => true,
    AttendanceStatus.canceladaSinAviso => true,
    AttendanceStatus.canceladaConAviso => false,
    AttendanceStatus.reprogramada => false,
  };

  /// Por defecto, el profesor recibe pago cuando la clase fue efectivamente dictada.
  bool get defaultPaysTeacher => this == AttendanceStatus.vista;

  String get dbValue => switch (this) {
    AttendanceStatus.vista => 'vista',
    AttendanceStatus.canceladaSinAviso => 'cancelada_sin_aviso',
    AttendanceStatus.canceladaConAviso => 'cancelada_con_aviso',
    AttendanceStatus.reprogramada => 'reprogramada',
  };

  static AttendanceStatus fromString(String value) {
    return switch (value) {
      'cancelada_sin_aviso' => AttendanceStatus.canceladaSinAviso,
      'cancelada_con_aviso' => AttendanceStatus.canceladaConAviso,
      'reprogramada' => AttendanceStatus.reprogramada,
      _ => AttendanceStatus.vista,
    };
  }
}

enum PaymentStatus {
  alDia,
  abonoParcial,
  pendiente;

  String get label => switch (this) {
    PaymentStatus.alDia => 'Al día',
    PaymentStatus.abonoParcial => 'Abono parcial',
    PaymentStatus.pendiente => 'Pago pendiente',
  };
}

enum BillingCycleStatus {
  planned,
  active,
  completed;

  String get label => switch (this) {
    BillingCycleStatus.planned => 'Planeado',
    BillingCycleStatus.active => 'En curso',
    BillingCycleStatus.completed => 'Completado',
  };

  String get dbValue => name;

  static BillingCycleStatus fromString(String value) {
    return switch (value) {
      'planned' => BillingCycleStatus.planned,
      'completed' => BillingCycleStatus.completed,
      _ => BillingCycleStatus.active,
    };
  }
}

class PeriodHelper {
  static const List<String> spanishMonths = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static String currentMonthIso() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  static String monthFromIsoDate(String isoDate) {
    final trimmed = isoDate.trim();
    if (trimmed.length >= 7 && trimmed[4] == '-') {
      final year = int.tryParse(trimmed.substring(0, 4));
      final month = int.tryParse(trimmed.substring(5, 7));
      if (year != null && month != null && month >= 1 && month <= 12) {
        return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
      }
    }
    return currentMonthIso();
  }

  static String addMonths(String ym, int delta) {
    final parts = ym.split('-');
    if (parts.length != 2) return currentMonthIso();
    final year = int.tryParse(parts[0]) ?? DateTime.now().year;
    final month = int.tryParse(parts[1]) ?? DateTime.now().month;
    final target = DateTime(year, month + delta, 1);
    return '${target.year}-${target.month.toString().padLeft(2, '0')}';
  }

  static String formatMonth(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (year == null || month == null || month < 1 || month > 12) return ym;
    return '${spanishMonths[month - 1]} $year';
  }

  static String defaultStartDateForMonth(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return DateFormat('yyyy-MM-dd').format(DateTime.now());
    return '${parts[0]}-${parts[1]}-01';
  }

  static String computeEndTime(String startTime, int durationMinutes) {
    final parts = startTime.trim().split(':');
    if (parts.length != 2) return startTime;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return startTime;
    final totalMinutes = (hour * 60 + minute + durationMinutes) % (24 * 60);
    final endH = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final endM = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$endH:$endM';
  }
}

class CopFormatter {
  static final NumberFormat _copDecimalFormat = NumberFormat.decimalPattern(
    'es_CO',
  );

  static String format(num amount) {
    return '\$ ${_copDecimalFormat.format(amount.round())}';
  }

  static String formatCompact(num amount) {
    final rounded = amount.round();
    if (rounded >= 1000000) {
      final millions = rounded / 1000000;
      return '\$ ${millions.toStringAsFixed(millions.truncateToDouble() == millions ? 0 : 1)}M';
    }
    return format(rounded);
  }
}

class AcademySettings {
  const AcademySettings({
    required this.academyName,
    required this.ownerTeacherName,
    required this.ownerPhone,
    required this.countryCode,
    required this.currencyCode,
    required this.paymentInstructions,
    required this.defaultMonthlyClasses,
    this.onboardingCompleted = false,
    this.planningStartMonth = '',
    this.themeMode = 'system',
  });

  final String academyName;
  final String ownerTeacherName;
  final String ownerPhone;
  final String countryCode;
  final String currencyCode;
  final String paymentInstructions;
  final int defaultMonthlyClasses;
  final bool onboardingCompleted;
  final String planningStartMonth;
  final String themeMode;

  factory AcademySettings.defaults() {
    return const AcademySettings(
      academyName: 'Mi Academia Musical',
      ownerTeacherName: 'Profe Principal',
      ownerPhone: '',
      countryCode: '57',
      currencyCode: 'COP',
      paymentInstructions: 'Nequi / Daviplata / Transferencia Bancolombia',
      defaultMonthlyClasses: 4,
      onboardingCompleted: false,
      planningStartMonth: '',
      themeMode: 'system',
    );
  }

  AcademySettings copyWith({
    String? academyName,
    String? ownerTeacherName,
    String? ownerPhone,
    String? countryCode,
    String? currencyCode,
    String? paymentInstructions,
    int? defaultMonthlyClasses,
    bool? onboardingCompleted,
    String? planningStartMonth,
    String? themeMode,
  }) {
    return AcademySettings(
      academyName: academyName ?? this.academyName,
      ownerTeacherName: ownerTeacherName ?? this.ownerTeacherName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      countryCode: countryCode ?? this.countryCode,
      currencyCode: currencyCode ?? this.currencyCode,
      paymentInstructions: paymentInstructions ?? this.paymentInstructions,
      defaultMonthlyClasses:
          defaultMonthlyClasses ?? this.defaultMonthlyClasses,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      planningStartMonth: planningStartMonth ?? this.planningStartMonth,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'academy_name': academyName,
      'owner_teacher_name': ownerTeacherName,
      'owner_phone': ownerPhone,
      'country_code': countryCode,
      'currency_code': currencyCode,
      'payment_instructions': paymentInstructions,
      'default_monthly_classes': defaultMonthlyClasses,
      'onboarding_completed': onboardingCompleted ? 1 : 0,
      'planning_start_month': planningStartMonth,
      'theme_mode': themeMode,
    };
  }

  factory AcademySettings.fromMap(Map<String, dynamic> map) {
    return AcademySettings(
      academyName:
          (map['academy_name'] as String?)?.trim().isNotEmpty == true
              ? map['academy_name'] as String
              : 'Mi Academia Musical',
      ownerTeacherName:
          (map['owner_teacher_name'] as String?)?.trim().isNotEmpty == true
              ? map['owner_teacher_name'] as String
              : 'Profe Principal',
      ownerPhone: (map['owner_phone'] as String?) ?? '',
      countryCode: (map['country_code'] as String?) ?? '57',
      currencyCode: (map['currency_code'] as String?) ?? 'COP',
      paymentInstructions:
          (map['payment_instructions'] as String?) ??
          'Nequi / Daviplata / Transferencia',
      defaultMonthlyClasses: (map['default_monthly_classes'] as int?) ?? 4,
      onboardingCompleted: (map['onboarding_completed'] as num? ?? 0).toInt() == 1,
      planningStartMonth: (map['planning_start_month'] as String?) ?? '',
      themeMode: (map['theme_mode'] as String?) ?? 'system',
    );
  }
}

class Room {
  const Room({
    required this.id,
    required this.name,
    this.colorHex = '#3949AB',
    this.isActive = true,
    this.sortOrder = 0,
  });

  final int id;
  final String name;
  final String colorHex;
  final bool isActive;
  final int sortOrder;

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'name': name,
      'color_hex': colorHex,
      'is_active': isActive ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  factory Room.fromMap(Map<String, dynamic> map) {
    return Room(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? 'Salón 1',
      colorHex: map['color_hex'] as String? ?? '#3949AB',
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }
}

class StudentInstrument {
  const StudentInstrument({
    required this.id,
    required this.studentId,
    required this.instrument,
    required this.teacherId,
    this.customTeacherRate,
    this.teacherName,
    this.teacherIsOwner = true,
  });

  final int id;
  final int studentId;
  final String instrument;
  final int teacherId;
  final double? customTeacherRate;
  final String? teacherName;
  final bool teacherIsOwner;

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'student_id': studentId,
      'instrument': instrument,
      'teacher_id': teacherId,
      'custom_teacher_rate': customTeacherRate,
    };
  }

  factory StudentInstrument.fromMap(Map<String, dynamic> map) {
    return StudentInstrument(
      id: (map['id'] as num?)?.toInt() ?? 0,
      studentId: (map['student_id'] as num?)?.toInt() ?? 0,
      instrument: map['instrument'] as String? ?? 'Guitarra',
      teacherId: (map['teacher_id'] as num?)?.toInt() ?? 1,
      customTeacherRate: (map['custom_teacher_rate'] as num?)?.toDouble(),
      teacherName: map['teacher_name'] as String?,
      teacherIsOwner: (map['teacher_is_owner'] as num? ?? 1).toInt() == 1,
    );
  }
}

class Teacher {
  const Teacher({
    required this.id,
    required this.name,
    required this.phone,
    required this.instruments,
    required this.defaultRatePerClass,
    required this.isOwner,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String phone;
  final String instruments;
  final double defaultRatePerClass;
  final bool isOwner;
  final bool isActive;

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'name': name,
      'phone': phone,
      'instruments': instruments,
      'default_rate_per_class': defaultRatePerClass,
      'is_owner': isOwner ? 1 : 0,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory Teacher.fromMap(Map<String, dynamic> map) {
    return Teacher(
      id: (map['id'] as num).toInt(),
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      instruments: map['instruments'] as String? ?? '',
      defaultRatePerClass:
          (map['default_rate_per_class'] as num?)?.toDouble() ?? 0.0,
      isOwner: (map['is_owner'] as num?)?.toInt() == 1,
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
    );
  }
}

class BillingCycle {
  const BillingCycle({
    required this.id,
    required this.studentId,
    required this.title,
    required this.billingType,
    required this.totalClasses,
    required this.classesTaken,
    required this.totalPrice,
    required this.amountPaid,
    required this.startDate,
    this.isActive = true,
    this.periodMonth = '',
    this.status = BillingCycleStatus.active,
    this.basePrice,
    this.discountPercent = 0.0,
  });

  final int id;
  final int studentId;
  final String title;
  final BillingType billingType;
  final int totalClasses;
  final int classesTaken;
  final double totalPrice;
  final double amountPaid;
  final String startDate;
  final bool isActive;
  final String periodMonth;
  final BillingCycleStatus status;
  final double? basePrice;
  final double discountPercent;

  String get resolvedPeriodMonth =>
      periodMonth.isNotEmpty
          ? periodMonth
          : PeriodHelper.monthFromIsoDate(startDate);
  double get resolvedBasePrice => basePrice ?? totalPrice;
  int get classesRemaining => (totalClasses - classesTaken).clamp(0, 9999);
  double get balanceDue => (totalPrice - amountPaid).clamp(0.0, double.infinity);
  bool get isPackCompleted => classesRemaining == 0;
  double get pricePerClass =>
      totalClasses > 0 ? totalPrice / totalClasses : totalPrice;

  double get classProgress =>
      totalClasses > 0 ? (classesTaken / totalClasses).clamp(0.0, 1.0) : 0.0;

  double get paymentProgress =>
      totalPrice > 0 ? (amountPaid / totalPrice).clamp(0.0, 1.0) : 1.0;

  PaymentStatus get paymentStatus {
    if (totalPrice <= 0 || amountPaid >= totalPrice) {
      return PaymentStatus.alDia;
    }
    if (amountPaid > 0) {
      return PaymentStatus.abonoParcial;
    }
    return PaymentStatus.pendiente;
  }

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'student_id': studentId,
      'title': title,
      'billing_type': billingType.name,
      'total_classes': totalClasses,
      'classes_taken': classesTaken,
      'total_price': totalPrice,
      'amount_paid': amountPaid,
      'start_date': startDate,
      'is_active': isActive ? 1 : 0,
      'period_month': resolvedPeriodMonth,
      'status': status.dbValue,
      'base_price': resolvedBasePrice,
      'discount_percent': discountPercent,
    };
  }

  factory BillingCycle.fromMap(Map<String, dynamic> map) {
    final startDate = map['start_date'] as String? ?? '';
    final isActive = (map['is_active'] as num? ?? 1).toInt() == 1;
    final rawTotalPrice = (map['total_price'] as num?)?.toDouble() ?? 0.0;
    return BillingCycle(
      id: (map['id'] as num).toInt(),
      studentId: (map['student_id'] as num).toInt(),
      title: map['title'] as String? ?? 'Mensualidad',
      billingType: BillingType.fromString(
        map['billing_type'] as String? ?? 'pack',
      ),
      totalClasses: (map['total_classes'] as num?)?.toInt() ?? 4,
      classesTaken: (map['classes_taken'] as num?)?.toInt() ?? 0,
      totalPrice: rawTotalPrice,
      amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0.0,
      startDate: startDate,
      isActive: isActive,
      periodMonth:
          (map['period_month'] as String?)?.isNotEmpty == true
              ? map['period_month'] as String
              : PeriodHelper.monthFromIsoDate(startDate),
      status: BillingCycleStatus.fromString(
        map['status'] as String? ?? (isActive ? 'active' : 'completed'),
      ),
      basePrice: (map['base_price'] as num?)?.toDouble() ?? rawTotalPrice,
      discountPercent: (map['discount_percent'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Student {
  const Student({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.guardianName,
    required this.guardianPhone,
    required this.modality,
    required this.instrument,
    required this.teacherId,
    required this.defaultBillingType,
    required this.defaultPackSize,
    required this.defaultPrice,
    this.customTeacherRate,
    required this.generalNotes,
    this.isActive = true,
    required this.createdAt,
    this.isScholarship = false,
    this.scholarshipPercent = 0.0,
    this.scholarshipType = ScholarshipType.percent,
    this.scholarshipValue = 0.0,
    this.scholarshipReason = '',
    this.teacherName,
    this.teacherIsOwner = true,
    this.activeCycle,
    this.enrolledInstruments = const [],
  });

  final int id;
  final String fullName;
  final String phone;
  final String guardianName;
  final String guardianPhone;
  final Modality modality;
  final String instrument;
  final int teacherId;
  final BillingType defaultBillingType;
  final int defaultPackSize;
  final double defaultPrice;
  final double? customTeacherRate;
  final String generalNotes;
  final bool isActive;
  final String createdAt;
  final bool isScholarship;
  final double scholarshipPercent;
  final ScholarshipType scholarshipType;
  final double scholarshipValue;
  final String scholarshipReason;

  // Joined / hydrated fields
  final String? teacherName;
  final bool teacherIsOwner;
  final BillingCycle? activeCycle;
  final List<StudentInstrument> enrolledInstruments;

  double get netDefaultPrice => ScholarshipCalculator.computeNetPrice(
    basePrice: defaultPrice,
    isScholarship: isScholarship,
    type: scholarshipType,
    value: scholarshipValue,
  );

  double get effectiveScholarshipPercent {
    if (!isScholarship) return 0.0;
    if (scholarshipType == ScholarshipType.percent) {
      return scholarshipValue.clamp(0.0, 100.0);
    }
    return ScholarshipCalculator.computeEffectivePercent(
      basePrice: defaultPrice,
      netPrice: netDefaultPrice,
    );
  }

  bool get isFullScholarship =>
      isScholarship &&
      (netDefaultPrice <= 0 || effectiveScholarshipPercent >= 100);

  bool get hasPartialScholarship =>
      isScholarship &&
      !isFullScholarship &&
      (netDefaultPrice < defaultPrice || effectiveScholarshipPercent > 0);

  String get scholarshipBadgeLabel {
    if (!isScholarship) return '';
    if (isFullScholarship) return 'Becado 100%';
    return switch (scholarshipType) {
      ScholarshipType.fixedPrice =>
        'Beca • ${CopFormatter.format(netDefaultPrice)}',
      ScholarshipType.fixedDiscount =>
        'Beca -${CopFormatter.format(scholarshipValue)}',
      ScholarshipType.percent =>
        'Beca ${ScholarshipCalculator.formatPercent(effectiveScholarshipPercent)}',
    };
  }

  List<String> get instrumentList {
    if (enrolledInstruments.isNotEmpty) {
      final seen = <String>{};
      final list = <String>[];
      for (final item in enrolledInstruments) {
        final name = item.instrument.trim();
        if (name.isNotEmpty && seen.add(name)) {
          list.add(name);
        }
      }
      if (list.isNotEmpty) return list;
    }
    final split =
        instrument
            .split(' + ')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
    return split.isNotEmpty ? split : ['Guitarra'];
  }

  String get instrumentsSummary => instrumentList.join(' + ');

  double get pricePerClass =>
      defaultPackSize > 0 ? netDefaultPrice / defaultPackSize : netDefaultPrice;

  String get contactPhone =>
      phone.trim().isNotEmpty ? phone.trim() : guardianPhone.trim();

  String get contactNameForMessage =>
      guardianName.trim().isNotEmpty ? guardianName.trim() : fullName.trim();

  PaymentStatus get paymentStatus =>
      activeCycle?.paymentStatus ?? PaymentStatus.alDia;

  double get balanceDue => activeCycle?.balanceDue ?? 0.0;
  double get amountPaid => activeCycle?.amountPaid ?? 0.0;
  int get classesTaken => activeCycle?.classesTaken ?? 0;
  int get totalClasses => activeCycle?.totalClasses ?? defaultPackSize;
  int get classesRemaining => activeCycle?.classesRemaining ?? 0;

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'full_name': fullName,
      'phone': phone,
      'guardian_name': guardianName,
      'guardian_phone': guardianPhone,
      'modality': modality.name,
      'instrument': instrument,
      'teacher_id': teacherId,
      'default_billing_type': defaultBillingType.name,
      'default_pack_size': defaultPackSize,
      'default_price': defaultPrice,
      'custom_teacher_rate': customTeacherRate,
      'general_notes': generalNotes,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'is_scholarship': isScholarship ? 1 : 0,
      'scholarship_percent': scholarshipPercent,
      'scholarship_type': scholarshipType.dbValue,
      'scholarship_value': scholarshipValue,
      'scholarship_reason': scholarshipReason,
    };
  }

  factory Student.fromMap(
    Map<String, dynamic> map, {
    BillingCycle? activeCycle,
    List<StudentInstrument> enrolledInstruments = const [],
  }) {
    final isSch = (map['is_scholarship'] as num? ?? 0).toInt() == 1;
    final schPercent = (map['scholarship_percent'] as num?)?.toDouble() ?? 0.0;
    final schType = ScholarshipType.fromString(
      map['scholarship_type'] as String? ?? 'percent',
    );
    final rawValue = (map['scholarship_value'] as num?)?.toDouble() ?? 0.0;
    final resolvedValue =
        (isSch && schType == ScholarshipType.percent && rawValue == 0.0)
            ? schPercent
            : rawValue;

    return Student(
      id: (map['id'] as num).toInt(),
      fullName: map['full_name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      guardianName: map['guardian_name'] as String? ?? '',
      guardianPhone: map['guardian_phone'] as String? ?? '',
      modality: Modality.fromString(map['modality'] as String? ?? 'academia'),
      instrument: map['instrument'] as String? ?? 'Guitarra',
      teacherId: (map['teacher_id'] as num?)?.toInt() ?? 1,
      defaultBillingType: BillingType.fromString(
        map['default_billing_type'] as String? ?? 'pack',
      ),
      defaultPackSize: (map['default_pack_size'] as num?)?.toInt() ?? 4,
      defaultPrice: (map['default_price'] as num?)?.toDouble() ?? 0.0,
      customTeacherRate: (map['custom_teacher_rate'] as num?)?.toDouble(),
      generalNotes: map['general_notes'] as String? ?? '',
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
      createdAt: map['created_at'] as String? ?? '',
      isScholarship: isSch,
      scholarshipPercent: schPercent,
      scholarshipType: schType,
      scholarshipValue: resolvedValue,
      scholarshipReason: map['scholarship_reason'] as String? ?? '',
      teacherName: map['teacher_name'] as String?,
      teacherIsOwner: (map['teacher_is_owner'] as num? ?? 1).toInt() == 1,
      activeCycle: activeCycle,
      enrolledInstruments: enrolledInstruments,
    );
  }
}

class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.cycleId,
    required this.studentId,
    required this.amount,
    required this.paymentDate,
    required this.method,
    required this.notes,
    this.studentName,
    this.modality,
    this.instrument,
  });

  final int id;
  final int cycleId;
  final int studentId;
  final double amount;
  final String paymentDate;
  final String method;
  final String notes;
  final String? studentName;
  final Modality? modality;
  final String? instrument;

  static const List<String> colombianMethods = [
    'Nequi',
    'Daviplata',
    'Bancolombia / Transferencia',
    'Efectivo',
    'Tarjeta',
    'Otro',
  ];

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'cycle_id': cycleId,
      'student_id': studentId,
      'amount': amount,
      'payment_date': paymentDate,
      'method': method,
      'notes': notes,
    };
  }

  factory PaymentTransaction.fromMap(Map<String, dynamic> map) {
    return PaymentTransaction(
      id: (map['id'] as num).toInt(),
      cycleId: (map['cycle_id'] as num).toInt(),
      studentId: (map['student_id'] as num).toInt(),
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paymentDate: map['payment_date'] as String? ?? '',
      method: map['method'] as String? ?? 'Efectivo',
      notes: map['notes'] as String? ?? '',
      studentName: map['student_name'] as String?,
      modality:
          map['modality'] != null
              ? Modality.fromString(map['modality'] as String)
              : null,
      instrument: map['instrument'] as String?,
    );
  }
}

class ClassSession {
  const ClassSession({
    required this.id,
    required this.cycleId,
    required this.studentId,
    required this.teacherId,
    required this.sessionDate,
    required this.status,
    required this.countsAsTaken,
    required this.topicNotes,
    required this.homework,
    required this.teacherRate,
    required this.teacherPaid,
    this.advanceId,
    this.studentName,
    this.instrument,
    this.teacherName,
    this.modality,
  });

  final int id;
  final int cycleId;
  final int studentId;
  final int teacherId;
  final String sessionDate;
  final AttendanceStatus status;
  final bool countsAsTaken;
  final String topicNotes;
  final String homework;
  final double teacherRate;
  final bool teacherPaid;
  final int? advanceId;

  // Joined fields
  final String? studentName;
  final String? instrument;
  final String? teacherName;
  final Modality? modality;

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'cycle_id': cycleId,
      'student_id': studentId,
      'teacher_id': teacherId,
      'session_date': sessionDate,
      'status': status.dbValue,
      'counts_as_taken': countsAsTaken ? 1 : 0,
      'topic_notes': topicNotes,
      'homework': homework,
      'teacher_rate': teacherRate,
      'teacher_paid': teacherPaid ? 1 : 0,
      'instrument': instrument ?? '',
      'advance_id': advanceId,
    };
  }

  factory ClassSession.fromMap(Map<String, dynamic> map) {
    final rawInst = map['instrument'] as String?;
    final fallbackInst = map['student_instrument'] as String?;
    return ClassSession(
      id: (map['id'] as num).toInt(),
      cycleId: (map['cycle_id'] as num).toInt(),
      studentId: (map['student_id'] as num).toInt(),
      teacherId: (map['teacher_id'] as num).toInt(),
      sessionDate: map['session_date'] as String? ?? '',
      status: AttendanceStatus.fromString(map['status'] as String? ?? 'vista'),
      countsAsTaken: (map['counts_as_taken'] as num? ?? 1).toInt() == 1,
      topicNotes: map['topic_notes'] as String? ?? '',
      homework: map['homework'] as String? ?? '',
      teacherRate: (map['teacher_rate'] as num?)?.toDouble() ?? 0.0,
      teacherPaid: (map['teacher_paid'] as num? ?? 0).toInt() == 1,
      advanceId: (map['advance_id'] as num?)?.toInt(),
      studentName: map['student_name'] as String?,
      instrument:
          (rawInst != null && rawInst.trim().isNotEmpty)
              ? rawInst
              : fallbackInst,
      teacherName: map['teacher_name'] as String?,
      modality:
          map['modality'] != null
              ? Modality.fromString(map['modality'] as String)
              : null,
    );
  }
}

class ScheduleEnrollment {
  const ScheduleEnrollment({
    required this.id,
    required this.scheduleId,
    required this.studentId,
    this.instrument = '',
    this.studentName,
    this.modality,
    this.classesTaken,
    this.totalClasses,
    this.isScholarship = false,
  });

  final int id;
  final int scheduleId;
  final int studentId;
  final String instrument;
  final String? studentName;
  final Modality? modality;
  final int? classesTaken;
  final int? totalClasses;
  final bool isScholarship;

  factory ScheduleEnrollment.fromMap(Map<String, dynamic> map) {
    return ScheduleEnrollment(
      id: (map['id'] as num?)?.toInt() ?? 0,
      scheduleId: (map['schedule_id'] as num?)?.toInt() ?? 0,
      studentId: (map['student_id'] as num).toInt(),
      instrument: map['instrument'] as String? ?? '',
      studentName: map['student_name'] as String?,
      modality:
          map['modality'] != null
              ? Modality.fromString(map['modality'] as String)
              : null,
      classesTaken: (map['classes_taken'] as num?)?.toInt(),
      totalClasses: (map['total_classes'] as num?)?.toInt(),
      isScholarship: (map['is_scholarship'] as num? ?? 0).toInt() == 1,
    );
  }
}

class ClassSchedule {
  const ClassSchedule({
    required this.id,
    required this.title,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    this.roomId,
    required this.roomName,
    required this.teacherId,
    required this.instrument,
    this.isActive = true,
    this.teacherName,
    this.enrollments = const [],
  });

  final int id;
  final String title;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final int durationMinutes;
  final int? roomId;
  final String roomName;
  final int teacherId;
  final String instrument;
  final bool isActive;
  final String? teacherName;
  final List<ScheduleEnrollment> enrollments;

  String get dayLabel => ScheduleSlot.dayNames[dayOfWeek] ?? 'Lunes';
  String get shortDayLabel => ScheduleSlot.shortDayNames[dayOfWeek] ?? 'Lun';
  String get resolvedEndTime =>
      endTime.trim().isNotEmpty
          ? endTime.trim()
          : PeriodHelper.computeEndTime(startTime, durationMinutes);
  String get timeRangeLabel => '$startTime - $resolvedEndTime';
  String get displayTitle =>
      title.trim().isNotEmpty
          ? title.trim()
          : (instrument.trim().isNotEmpty ? instrument.trim() : 'Clase grupal');

  factory ClassSchedule.fromMap(
    Map<String, dynamic> map, {
    List<ScheduleEnrollment> enrollments = const [],
  }) {
    final start = map['start_time'] as String? ?? '16:00';
    final dur = (map['duration_minutes'] as num?)?.toInt() ?? 60;
    final rawEnd = map['end_time'] as String? ?? '';
    return ClassSchedule(
      id: (map['id'] as num).toInt(),
      title: map['title'] as String? ?? '',
      dayOfWeek: (map['day_of_week'] as num?)?.toInt() ?? 1,
      startTime: start,
      endTime:
          rawEnd.trim().isNotEmpty
              ? rawEnd
              : PeriodHelper.computeEndTime(start, dur),
      durationMinutes: dur,
      roomId: (map['room_id'] as num?)?.toInt(),
      roomName:
          (map['resolved_room_name'] as String?) ??
          (map['room_name'] as String?) ??
          'Salón 1',
      teacherId: (map['teacher_id'] as num?)?.toInt() ?? 1,
      instrument: map['instrument'] as String? ?? 'Guitarra',
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
      teacherName: map['teacher_name'] as String?,
      enrollments: enrollments,
    );
  }
}

class ScheduleSlot {
  const ScheduleSlot({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.dayOfWeek,
    required this.startTime,
    required this.durationMinutes,
    required this.room,
    this.studentName,
    this.instrument,
    this.teacherName,
    this.modality,
  });

  final int id;
  final int studentId;
  final int teacherId;
  final int dayOfWeek; // 1 = Lunes .. 7 = Domingo
  final String startTime; // "16:00"
  final int durationMinutes;
  final String room;

  final String? studentName;
  final String? instrument;
  final String? teacherName;
  final Modality? modality;

  static const Map<int, String> dayNames = {
    1: 'Lunes',
    2: 'Martes',
    3: 'Miércoles',
    4: 'Jueves',
    5: 'Viernes',
    6: 'Sábado',
    7: 'Domingo',
  };

  static const Map<int, String> shortDayNames = {
    1: 'Lun',
    2: 'Mar',
    3: 'Mié',
    4: 'Jue',
    5: 'Vie',
    6: 'Sáb',
    7: 'Dom',
  };

  String get dayLabel => dayNames[dayOfWeek] ?? 'Lunes';
  String get shortDayLabel => shortDayNames[dayOfWeek] ?? 'Lun';

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'student_id': studentId,
      'teacher_id': teacherId,
      'day_of_week': dayOfWeek,
      'start_time': startTime,
      'duration_minutes': durationMinutes,
      'room': room,
    };
  }

  factory ScheduleSlot.fromMap(Map<String, dynamic> map) {
    return ScheduleSlot(
      id: (map['id'] as num).toInt(),
      studentId: (map['student_id'] as num).toInt(),
      teacherId: (map['teacher_id'] as num).toInt(),
      dayOfWeek: (map['day_of_week'] as num?)?.toInt() ?? 1,
      startTime: map['start_time'] as String? ?? '16:00',
      durationMinutes: (map['duration_minutes'] as num?)?.toInt() ?? 60,
      room: map['room'] as String? ?? 'Salón Principal',
      studentName: map['student_name'] as String?,
      instrument: map['instrument'] as String?,
      teacherName: map['teacher_name'] as String?,
      modality:
          map['modality'] != null
              ? Modality.fromString(map['modality'] as String)
              : null,
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.expenseDate,
    required this.modality,
    this.paymentMethod = 'Efectivo',
  });

  final int id;
  final String category;
  final String description;
  final double amount;
  final String expenseDate;
  final Modality modality;
  final String paymentMethod;

  static const List<String> standardCategories = [
    'Pago a Profesores',
    'Arriendo',
    'Servicios Públicos',
    'Instrumentos y Mantenimiento',
    'Publicidad',
    'Transporte / Domicilios',
    'Otro',
  ];

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'category': category,
      'description': description,
      'amount': amount,
      'expense_date': expenseDate,
      'modality': modality.name,
      'payment_method': paymentMethod,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: (map['id'] as num).toInt(),
      category: map['category'] as String? ?? 'Otro',
      description: map['description'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      expenseDate: map['expense_date'] as String? ?? '',
      modality: Modality.fromString(map['modality'] as String? ?? 'academia'),
      paymentMethod: map['payment_method'] as String? ?? 'Efectivo',
    );
  }
}

class ExtraIncome {
  const ExtraIncome({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
    required this.incomeDate,
    required this.modality,
    this.paymentMethod = 'Nequi',
  });

  final int id;
  final String category;
  final String description;
  final double amount;
  final String incomeDate;
  final Modality modality;
  final String paymentMethod;

  static const List<String> standardCategories = [
    'Matrículas / Inscripciones',
    'Venta de Accesorios / Instrumentos',
    'Alquiler de Salón',
    'Conciertos / Recitales',
    'Talleres / Seminarios',
    'Donación / Apoyo',
    'Otro',
  ];

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'category': category,
      'description': description,
      'amount': amount,
      'income_date': incomeDate,
      'modality': modality.name,
      'payment_method': paymentMethod,
    };
  }

  factory ExtraIncome.fromMap(Map<String, dynamic> map) {
    return ExtraIncome(
      id: (map['id'] as num).toInt(),
      category: map['category'] as String? ?? 'Otro',
      description: map['description'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      incomeDate: map['income_date'] as String? ?? '',
      modality: Modality.fromString(map['modality'] as String? ?? 'academia'),
      paymentMethod: map['payment_method'] as String? ?? 'Nequi',
    );
  }
}

class FinanceCategory {
  const FinanceCategory({
    required this.id,
    required this.type,
    required this.name,
    this.isDefault = false,
  });

  final int id;
  final String type; // 'income' | 'expense'
  final String name;
  final bool isDefault;

  bool get isIncome => type == 'income';
  bool get isExpense => type == 'expense';

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'type': type,
      'name': name,
      'is_default': isDefault ? 1 : 0,
    };
  }

  factory FinanceCategory.fromMap(Map<String, dynamic> map) {
    return FinanceCategory(
      id: (map['id'] as num).toInt(),
      type: map['type'] as String? ?? 'expense',
      name: map['name'] as String? ?? 'Otro',
      isDefault: (map['is_default'] as num? ?? 0).toInt() == 1,
    );
  }
}

class CategoryBreakdownItem {
  const CategoryBreakdownItem({
    required this.category,
    required this.amount,
    required this.percentage,
    required this.count,
  });

  final String category;
  final double amount;
  final double percentage;
  final int count;
}

class PaymentMethodBalance {
  const PaymentMethodBalance({
    required this.method,
    required this.income,
    required this.expenses,
  });

  final String method;
  final double income;
  final double expenses;

  double get net => income - expenses;
}

enum FinanceMovementKind { studentPayment, extraIncome, expense }

class UnifiedFinanceMovement {
  const UnifiedFinanceMovement({
    required this.id,
    required this.kind,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.paymentMethod,
    required this.amount,
    this.modality,
    this.studentPayment,
    this.extraIncome,
    this.expense,
  });

  final int id;
  final FinanceMovementKind kind;
  final String date;
  final String title;
  final String subtitle;
  final String category;
  final String paymentMethod;
  final double amount;
  final Modality? modality;
  final PaymentTransaction? studentPayment;
  final ExtraIncome? extraIncome;
  final Expense? expense;

  bool get isIncome =>
      kind == FinanceMovementKind.studentPayment ||
      kind == FinanceMovementKind.extraIncome;
}

class TeacherAdvance {
  const TeacherAdvance({
    required this.id,
    required this.teacherId,
    required this.periodMonth,
    required this.amount,
    this.prepaidClassesCount,
    required this.coversFullMonth,
    required this.paymentDate,
    required this.paymentMethod,
    required this.notes,
    this.expenseId,
    this.usedAmount = 0.0,
  });

  final int id;
  final int teacherId;
  final String periodMonth;
  final double amount;
  final int? prepaidClassesCount;
  final bool coversFullMonth;
  final String paymentDate;
  final String paymentMethod;
  final String notes;
  final int? expenseId;
  final double usedAmount;

  double get remainingAmount =>
      (amount - usedAmount).clamp(0.0, double.infinity);

  factory TeacherAdvance.fromMap(
    Map<String, dynamic> map, {
    double usedAmount = 0.0,
  }) {
    return TeacherAdvance(
      id: (map['id'] as num).toInt(),
      teacherId: (map['teacher_id'] as num).toInt(),
      periodMonth: map['period_month'] as String? ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      prepaidClassesCount: (map['prepaid_classes_count'] as num?)?.toInt(),
      coversFullMonth: (map['covers_full_month'] as num? ?? 0).toInt() == 1,
      paymentDate: map['payment_date'] as String? ?? '',
      paymentMethod: map['payment_method'] as String? ?? 'Nequi',
      notes: map['notes'] as String? ?? '',
      expenseId: (map['expense_id'] as num?)?.toInt(),
      usedAmount: usedAmount,
    );
  }
}

class TeacherPayrollSummary {
  const TeacherPayrollSummary({
    required this.teacher,
    required this.assignedStudentsCount,
    required this.unpaidSessions,
    required this.paidSessionsCount,
    required this.paidTotalAmount,
    this.advances = const [],
  });

  final Teacher teacher;
  final int assignedStudentsCount;
  final List<ClassSession> unpaidSessions;
  final int paidSessionsCount;
  final double paidTotalAmount;
  final List<TeacherAdvance> advances;

  int get unpaidClassesCount => unpaidSessions.length;
  double get unpaidTotalAmount =>
      unpaidSessions.fold(0.0, (sum, item) => sum + item.teacherRate);

  double get totalAdvancesAmount =>
      advances.fold(0.0, (sum, item) => sum + item.amount);

  TeacherAdvance? advanceForMonth(String periodMonth) {
    TeacherAdvance? partial;
    for (final adv in advances) {
      if (adv.periodMonth == periodMonth) {
        if (adv.coversFullMonth) return adv;
        partial ??= adv;
      }
    }
    return partial;
  }

  bool isMonthPrepaidInFull(String periodMonth) {
    return advances.any(
      (adv) => adv.periodMonth == periodMonth && adv.coversFullMonth,
    );
  }

  double remainingAdvanceCreditForMonth(String periodMonth) {
    return advances
        .where((adv) => adv.periodMonth == periodMonth && !adv.coversFullMonth)
        .fold(0.0, (sum, adv) => sum + adv.remainingAmount);
  }
}

class FinancialSummary {
  const FinancialSummary({
    required this.academiaIncome,
    required this.particularIncome,
    required this.academiaPendingReceivables,
    required this.particularPendingReceivables,
    required this.academiaExpenses,
    required this.particularExpenses,
    required this.unpaidTeachersTotal,
    this.academiaExtraIncome = 0.0,
    this.particularExtraIncome = 0.0,
  });

  final double academiaIncome;
  final double particularIncome;
  final double academiaPendingReceivables;
  final double particularPendingReceivables;
  final double academiaExpenses;
  final double particularExpenses;
  final double unpaidTeachersTotal;
  final double academiaExtraIncome;
  final double particularExtraIncome;

  double get totalIncome => academiaIncome + particularIncome;
  double get totalExtraIncome => academiaExtraIncome + particularExtraIncome;
  double get totalStudentPaymentsIncome =>
      (totalIncome - totalExtraIncome).clamp(0.0, double.infinity);
  double get totalPendingReceivables =>
      academiaPendingReceivables + particularPendingReceivables;
  double get totalExpenses => academiaExpenses + particularExpenses;
  double get netProfit => totalIncome - totalExpenses;
  double get academiaNetProfit => academiaIncome - academiaExpenses;
  double get particularNetProfit => particularIncome - particularExpenses;
}

class MusicInstruments {
  static const List<String> common = [
    'Guitarra',
    'Piano / Teclado',
    'Técnica Vocal / Canto',
    'Batería',
    'Violín',
    'Bajo Eléctrico',
    'Ukulele',
    'Acordeón',
    'Saxofón',
    'Iniciación Musical',
    'Teoría / Gramática',
  ];
}

class ScholarshipReasons {
  static const List<String> common = [
    'Rendimiento / Talento',
    'Condición económica',
    'Familiar / Hermano',
    'Convenio / Iglesia',
    'Otro',
  ];
}

class MonthlyFinancePoint {
  const MonthlyFinancePoint({
    required this.periodMonth,
    required this.shortLabel,
    required this.income,
    required this.expenses,
  });

  final String periodMonth;
  final String shortLabel;
  final double income;
  final double expenses;

  double get netProfit => income - expenses;
}

class ScheduleConflict {
  const ScheduleConflict({
    required this.reason,
    required this.existing,
  });

  final String reason;
  final ClassSchedule existing;
}
