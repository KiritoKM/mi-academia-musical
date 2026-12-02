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
  });

  final String academyName;
  final String ownerTeacherName;
  final String ownerPhone;
  final String countryCode;
  final String currencyCode;
  final String paymentInstructions;
  final int defaultMonthlyClasses;
  final bool onboardingCompleted;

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
    };
  }

  factory BillingCycle.fromMap(Map<String, dynamic> map) {
    return BillingCycle(
      id: (map['id'] as num).toInt(),
      studentId: (map['student_id'] as num).toInt(),
      title: map['title'] as String? ?? 'Mensualidad',
      billingType: BillingType.fromString(
        map['billing_type'] as String? ?? 'pack',
      ),
      totalClasses: (map['total_classes'] as num?)?.toInt() ?? 4,
      classesTaken: (map['classes_taken'] as num?)?.toInt() ?? 0,
      totalPrice: (map['total_price'] as num?)?.toDouble() ?? 0.0,
      amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0.0,
      startDate: map['start_date'] as String? ?? '',
      isActive: (map['is_active'] as num? ?? 1).toInt() == 1,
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
    this.teacherName,
    this.teacherIsOwner = true,
    this.activeCycle,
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

  // Joined / hydrated fields
  final String? teacherName;
  final bool teacherIsOwner;
  final BillingCycle? activeCycle;

  double get pricePerClass =>
      defaultPackSize > 0 ? defaultPrice / defaultPackSize : defaultPrice;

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
    };
  }

  factory Student.fromMap(
    Map<String, dynamic> map, {
    BillingCycle? activeCycle,
  }) {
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
      teacherName: map['teacher_name'] as String?,
      teacherIsOwner: (map['teacher_is_owner'] as num? ?? 1).toInt() == 1,
      activeCycle: activeCycle,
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
    };
  }

  factory ClassSession.fromMap(Map<String, dynamic> map) {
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
  });

  final int id;
  final String category;
  final String description;
  final double amount;
  final String expenseDate;
  final Modality modality;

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
  });

  final Teacher teacher;
  final int assignedStudentsCount;
  final List<ClassSession> unpaidSessions;
  final int paidSessionsCount;
  final double paidTotalAmount;

  int get unpaidClassesCount => unpaidSessions.length;
  double get unpaidTotalAmount =>
      unpaidSessions.fold(0.0, (sum, item) => sum + item.teacherRate);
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
  });

  final double academiaIncome;
  final double particularIncome;
  final double academiaPendingReceivables;
  final double particularPendingReceivables;
  final double academiaExpenses;
  final double particularExpenses;
  final double unpaidTeachersTotal;

  double get totalIncome => academiaIncome + particularIncome;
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
