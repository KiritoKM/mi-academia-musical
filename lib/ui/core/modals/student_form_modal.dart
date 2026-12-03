import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../../domain/models/models.dart';
import '../../view_models/app_view_model.dart';
import '../app_theme.dart';
import '../widgets/app_bottom_sheet.dart';
import '../widgets/brand_icons.dart';

class StudentFormModal {
  static Future<void> show(
    BuildContext context, {
    required AppViewModel viewModel,
    Student? existingStudent,
  }) async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => _StudentFormSheet(
        viewModel: viewModel,
        existingStudent: existingStudent,
      ),
    );
  }
}

class _StudentFormSheet extends StatefulWidget {
  final AppViewModel viewModel;
  final Student? existingStudent;

  const _StudentFormSheet({
    required this.viewModel,
    this.existingStudent,
  });

  @override
  State<_StudentFormSheet> createState() => _StudentFormSheetState();
}

class _StudentFormSheetState extends State<_StudentFormSheet> {
  late final bool isEditing;
  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController guardianNameController;
  late final TextEditingController guardianPhoneController;
  late final TextEditingController instrumentController;
  late final TextEditingController packSizeController;
  late final TextEditingController priceController;
  late final TextEditingController customTeacherRateController;
  late final TextEditingController notesController;
  late final TextEditingController initialPaymentController;
  late final TextEditingController scheduleTimeController;
  late final TextEditingController scheduleRoomController;
  late final TextEditingController customInstrumentController;
  late final TextEditingController scholarshipPercentController;
  late final TextEditingController scholarshipReasonController;

  late String initialPaymentMethod;
  late bool addInitialSchedule;
  late bool showGuardianAndNotes;
  late final Set<int> selectedDaysOfWeek;
  final Set<int> selectedExistingScheduleIds = <int>{};
  int? selectedScheduleRoomId;
  late final Set<String> selectedInstruments;
  late final Map<String, int> teacherByInstrument;
  late bool isScholarship;
  late ScholarshipType scholarshipType;
  late Modality selectedModality;
  late BillingType selectedBillingType;
  late int selectedTeacherId;
  bool updateActiveCycleOnEdit = true;

  AppViewModel get viewModel => widget.viewModel;
  Student? get existingStudent => widget.existingStudent;

  void setModalState(VoidCallback fn) => setState(fn);

  String _formatEditableValue(ScholarshipType type, double value) {
    if (type == ScholarshipType.percent) {
      if ((value - value.roundToDouble()).abs() < 0.005) {
        return value.round().toString();
      }
      return value
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return value.round().toString();
  }

  double _currentScholarshipValue() {
    final parsed = ScholarshipCalculator.parseDecimalInput(
      scholarshipPercentController.text,
    );
    return (parsed ?? 0.0).clamp(0.0, double.infinity).toDouble();
  }

  double _currentNetPrice() {
    final base = double.tryParse(priceController.text.trim()) ?? 0.0;
    return ScholarshipCalculator.computeNetPrice(
      basePrice: base,
      isScholarship: isScholarship,
      type: scholarshipType,
      value: _currentScholarshipValue(),
    );
  }

  @override
  void initState() {
    super.initState();
    isEditing = existingStudent != null;
    nameController = TextEditingController(
      text: existingStudent?.fullName ?? '',
    );
    phoneController = TextEditingController(
      text: existingStudent?.phone ?? '',
    );
    guardianNameController = TextEditingController(
      text: existingStudent?.guardianName ?? '',
    );
    guardianPhoneController = TextEditingController(
      text: existingStudent?.guardianPhone ?? '',
    );
    instrumentController = TextEditingController(
      text: existingStudent?.instrument ?? 'Guitarra',
    );
    packSizeController = TextEditingController(
      text:
          (existingStudent?.defaultPackSize ??
                  viewModel.settings.defaultMonthlyClasses)
              .toString(),
    );
    priceController = TextEditingController(
      text: (existingStudent?.defaultPrice ?? 160000).round().toString(),
    );
    customTeacherRateController = TextEditingController(
      text:
          existingStudent?.customTeacherRate != null
              ? existingStudent!.customTeacherRate!.round().toString()
              : '',
    );
    notesController = TextEditingController(
      text: existingStudent?.generalNotes ?? '',
    );
    initialPaymentController = TextEditingController(text: '0');
    initialPaymentMethod = PaymentTransaction.colombianMethods.first;
    addInitialSchedule = true;
    showGuardianAndNotes =
        isEditing &&
        (existingStudent!.guardianName.trim().isNotEmpty ||
            existingStudent!.guardianPhone.trim().isNotEmpty ||
            existingStudent!.generalNotes.trim().isNotEmpty);

    selectedDaysOfWeek = <int>{DateTime.now().weekday};
    scheduleTimeController = TextEditingController(text: '16:00');
    scheduleRoomController = TextEditingController(
      text:
          viewModel.rooms.isNotEmpty
              ? viewModel.rooms.first.name
              : 'Salón 1',
    );
    selectedScheduleRoomId =
        viewModel.rooms.isNotEmpty ? viewModel.rooms.first.id : null;

    selectedInstruments = <String>{
      if (existingStudent != null)
        ...existingStudent!.instrumentList
      else
        'Guitarra',
    };
    customInstrumentController = TextEditingController();
    teacherByInstrument = <String, int>{
      if (existingStudent != null)
        for (final si in existingStudent!.enrolledInstruments)
          si.instrument: si.teacherId,
    };

    isScholarship = existingStudent?.isScholarship ?? false;
    scholarshipType =
        existingStudent?.scholarshipType ?? ScholarshipType.percent;
    scholarshipPercentController = TextEditingController(
      text:
          existingStudent != null && existingStudent!.isScholarship
              ? _formatEditableValue(
                scholarshipType,
                existingStudent!.scholarshipValue,
              )
              : '100',
    );
    scholarshipReasonController = TextEditingController(
      text: existingStudent?.scholarshipReason ?? '',
    );

    selectedModality =
        existingStudent?.modality ??
        (viewModel.modalityFilter ?? Modality.academia);
    selectedBillingType =
        existingStudent?.defaultBillingType ?? BillingType.pack;
    selectedTeacherId =
        existingStudent?.teacherId ??
        (viewModel.teachers.isNotEmpty ? viewModel.teachers.first.id : 1);
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    guardianNameController.dispose();
    guardianPhoneController.dispose();
    instrumentController.dispose();
    packSizeController.dispose();
    priceController.dispose();
    customTeacherRateController.dispose();
    notesController.dispose();
    initialPaymentController.dispose();
    scheduleTimeController.dispose();
    scheduleRoomController.dispose();
    customInstrumentController.dispose();
    scholarshipPercentController.dispose();
    scholarshipReasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.academyColors;
    final cs = Theme.of(context).colorScheme;
    final selectedTeacher = viewModel.findTeacherById(selectedTeacherId);
    final isExternalTeacher =
        selectedTeacher != null && !selectedTeacher.isOwner;

    return AppBottomSheet(
              title: isEditing ? 'Editar Estudiante' : 'Nuevo Estudiante',
              subtitle:
                  isEditing
                      ? existingStudent!.fullName
                      : 'Perfil, plan de cobro y horario semanal',
              icon:
                  isEditing
                      ? Icons.edit_outlined
                      : Icons.person_add_alt_1_rounded,
              footer: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.save_outlined),
                  label: Text(
                    isEditing
                        ? 'Guardar Cambios'
                        : 'Crear Estudiante e Iniciar Ciclo',
                  ),
                  onPressed: () async {
                    final fullName = nameController.text.trim();
                    if (fullName.isEmpty) return;

                    HapticFeedback.lightImpact();
                    final packSize =
                        selectedBillingType == BillingType.single
                            ? 1
                            : (int.tryParse(packSizeController.text.trim()) ??
                                4);
                    final price =
                        double.tryParse(priceController.text.trim()) ?? 0.0;
                    final customRate =
                        customTeacherRateController.text.trim().isNotEmpty
                            ? double.tryParse(
                              customTeacherRateController.text.trim(),
                            )
                            : null;

                    final resolvedInstruments =
                        selectedInstruments
                            .map(
                              (inst) => (
                                instrument: inst,
                                teacherId:
                                    teacherByInstrument[inst] ??
                                    selectedTeacherId,
                                customTeacherRate: customRate,
                              ),
                            )
                            .toList();
                    final summaryInst = selectedInstruments.join(' + ');
                    final schValue =
                        isScholarship ? _currentScholarshipValue() : 0.0;
                    final net = ScholarshipCalculator.computeNetPrice(
                      basePrice: price,
                      isScholarship: isScholarship,
                      type: scholarshipType,
                      value: schValue,
                    );
                    final pct =
                        isScholarship
                            ? (scholarshipType == ScholarshipType.percent
                                ? schValue.clamp(0.0, 100.0)
                                : ScholarshipCalculator.computeEffectivePercent(
                                  basePrice: price,
                                  netPrice: net,
                                ))
                            : 0.0;

                    if (isEditing) {
                      await viewModel.updateStudent(
                        studentId: existingStudent!.id,
                        fullName: fullName,
                        phone: phoneController.text,
                        guardianName: guardianNameController.text,
                        guardianPhone: guardianPhoneController.text,
                        modality: selectedModality,
                        instrument: summaryInst,
                        teacherId: selectedTeacherId,
                        defaultBillingType: selectedBillingType,
                        defaultPackSize: packSize,
                        defaultPrice: price,
                        customTeacherRate: customRate,
                        generalNotes: notesController.text,
                        updateCurrentCycleTotals: updateActiveCycleOnEdit,
                        instruments: resolvedInstruments,
                        isScholarship: isScholarship,
                        scholarshipPercent: pct,
                        scholarshipType: scholarshipType,
                        scholarshipValue: schValue,
                        scholarshipReason: scholarshipReasonController.text,
                      );
                    } else {
                      final initialPaid =
                          double.tryParse(
                            initialPaymentController.text.trim(),
                          ) ??
                          0.0;
                      final multiSchedules =
                          addInitialSchedule && selectedDaysOfWeek.isNotEmpty
                              ? selectedDaysOfWeek
                                  .map(
                                    (day) => (
                                      dayOfWeek: day,
                                      startTime:
                                          scheduleTimeController.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? scheduleTimeController.text
                                                  .trim()
                                              : '16:00',
                                      durationMinutes: 60,
                                      roomId: selectedScheduleRoomId,
                                      roomName:
                                          scheduleRoomController.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? scheduleRoomController.text
                                                  .trim()
                                              : 'Salón 1',
                                      instrument: summaryInst,
                                    ),
                                  )
                                  .toList()
                              : null;
                      await viewModel.createStudent(
                        fullName: fullName,
                        phone: phoneController.text,
                        guardianName: guardianNameController.text,
                        guardianPhone: guardianPhoneController.text,
                        modality: selectedModality,
                        instrument: summaryInst,
                        teacherId: selectedTeacherId,
                        billingType: selectedBillingType,
                        packSize: packSize,
                        price: price,
                        customTeacherRate: customRate,
                        generalNotes: notesController.text,
                        initialCycleTitle:
                            selectedBillingType == BillingType.single
                                ? 'Clase Suelta'
                                : 'Mensualidad ($packSize clases)',
                        initialPaymentAmount: initialPaid,
                        initialPaymentMethod: initialPaymentMethod,
                        instruments: resolvedInstruments,
                        isScholarship: isScholarship,
                        scholarshipPercent: pct,
                        scholarshipType: scholarshipType,
                        scholarshipValue: schValue,
                        scholarshipReason: scholarshipReasonController.text,
                        existingScheduleIds:
                            addInitialSchedule
                                ? selectedExistingScheduleIds.toList()
                                : null,
                        multipleSchedules: multiSchedules,
                      );
                    }

                    if (context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // SECCIÓN 1: Perfil e Instrumentos
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<Modality>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: Modality.academia,
                          icon: Icon(Icons.school_rounded, size: 17),
                          label: Text('Mi Academia'),
                        ),
                        ButtonSegment(
                          value: Modality.particular,
                          icon: Icon(Icons.person_pin_circle_rounded, size: 17),
                          label: Text('Particular'),
                        ),
                      ],
                      selected: {selectedModality},
                      onSelectionChanged: (val) {
                        HapticFeedback.selectionClick();
                        setModalState(() {
                          selectedModality = val.first;
                          if (selectedModality == Modality.particular) {
                            final owner = viewModel.teachers.where(
                              (t) => t.isOwner,
                            );
                            if (owner.isNotEmpty) {
                              selectedTeacherId = owner.first.id;
                            }
                            scheduleRoomController.text = 'Domicilio / Virtual';
                          } else {
                            scheduleRoomController.text =
                                viewModel.rooms.isNotEmpty
                                    ? viewModel.rooms.first.name
                                    : 'Salón 1';
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombre completo *',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Celular / WhatsApp',
                      hintText: '3001234567',
                      prefixIcon: Icon(Icons.phone_iphone_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Instrumentos (puedes elegir varios)',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children:
                        {
                          ...MusicInstruments.common,
                          ...selectedInstruments,
                        }.map((inst) {
                          final isSelected = selectedInstruments.contains(inst);
                          return FilterChip(
                            label: Text(
                              inst,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            selected: isSelected,
                            onSelected: (checked) {
                              setModalState(() {
                                if (checked) {
                                  selectedInstruments.add(inst);
                                  teacherByInstrument.putIfAbsent(
                                    inst,
                                    () => selectedTeacherId,
                                  );
                                } else if (selectedInstruments.length > 1) {
                                  selectedInstruments.remove(inst);
                                }
                                instrumentController.text = selectedInstruments
                                    .join(' + ');
                              });
                            },
                          );
                        }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: customInstrumentController,
                          decoration: const InputDecoration(
                            labelText: 'Otro instrumento (opcional)',
                            hintText: 'Ej. Chelo, Flauta',
                            prefixIcon: Icon(Icons.music_note_rounded),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () {
                          final extra = customInstrumentController.text.trim();
                          if (extra.isEmpty) return;
                          setModalState(() {
                            selectedInstruments.add(extra);
                            teacherByInstrument.putIfAbsent(
                              extra,
                              () => selectedTeacherId,
                            );
                            instrumentController.text = selectedInstruments
                                .join(' + ');
                            customInstrumentController.clear();
                          });
                        },
                        child: const Text('Añadir'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: selectedTeacherId,
                    decoration: InputDecoration(
                      labelText:
                          selectedInstruments.length > 1
                              ? 'Profesor principal'
                              : 'Profesor asignado',
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    items:
                        viewModel.teachers.map((t) {
                          final suffix =
                              t.isOwner
                                  ? ' (Tú)'
                                  : ' (${CopFormatter.format(t.defaultRatePerClass)}/clase)';
                          return DropdownMenuItem<int>(
                            value: t.id,
                            child: Text(
                              '${t.name}$suffix',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => selectedTeacherId = val);
                      }
                    },
                  ),
                  if (selectedInstruments.length > 1 &&
                      viewModel.teachers.length > 1) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Profesor por instrumento',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...selectedInstruments.map((inst) {
                      final assignedId =
                          teacherByInstrument[inst] ?? selectedTeacherId;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: assignedId,
                          decoration: InputDecoration(
                            labelText: inst,
                            isDense: true,
                          ),
                          items:
                              viewModel.teachers.map((t) {
                                return DropdownMenuItem<int>(
                                  value: t.id,
                                  child: Text(
                                    t.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                );
                              }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(
                                () => teacherByInstrument[inst] = val,
                              );
                            }
                          },
                        ),
                      );
                    }),
                  ],
                  if (isExternalTeacher) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customTeacherRateController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText:
                            'Tarifa especial para ${selectedTeacher.name} (opcional)',
                        prefixText: r'$ ',
                        helperText:
                            'Base: ${CopFormatter.format(selectedTeacher.defaultRatePerClass)} / clase',
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 14),

                  // SECCIÓN 2: Plan de Cobro y Beca
                  Text(
                    'Plan de cobro y beca',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<BillingType>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: BillingType.pack,
                          label: Text('Mensualidad'),
                        ),
                        ButtonSegment(
                          value: BillingType.single,
                          label: Text('Clase Suelta'),
                        ),
                      ],
                      selected: {selectedBillingType},
                      onSelectionChanged: (val) {
                        setModalState(() {
                          selectedBillingType = val.first;
                          if (selectedBillingType == BillingType.single) {
                            packSizeController.text = '1';
                          } else if (packSizeController.text == '1') {
                            packSizeController.text = '4';
                          }
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      if (selectedBillingType == BillingType.pack) ...[
                        Expanded(
                          child: TextField(
                            controller: packSizeController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Clases / mes',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: priceController,
                          onChanged: (_) => setModalState(() {}),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText:
                                selectedBillingType == BillingType.single
                                    ? 'Precio Clase (COP)'
                                    : 'Precio Base (COP)',
                            prefixText: r'$ ',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: isScholarship ? c.goldContainer : c.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color:
                            isScholarship
                                ? c.gold.withValues(alpha: 0.4)
                                : c.borderSubtle,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SwitchListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Estudiante con Beca',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              'Rendimiento, talento o apoyo económico',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.textSecondary,
                              ),
                            ),
                            value: isScholarship,
                            onChanged: (val) {
                              setModalState(() {
                                isScholarship = val;
                                if (val &&
                                    scholarshipPercentController.text
                                        .trim()
                                        .isEmpty) {
                                  scholarshipPercentController.text = '100';
                                }
                              });
                            },
                          ),
                          if (isScholarship) ...[
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<ScholarshipType>(
                                showSelectedIcon: false,
                                segments: const [
                                  ButtonSegment(
                                    value: ScholarshipType.fixedPrice,
                                    label: Text(
                                      'Tarifa',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: ScholarshipType.fixedDiscount,
                                    label: Text(
                                      'Desc. COP',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: ScholarshipType.percent,
                                    label: Text(
                                      'Porcentaje %',
                                      style: TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                ],
                                selected: {scholarshipType},
                                onSelectionChanged: (val) {
                                  final nextType = val.first;
                                  if (nextType == scholarshipType) return;
                                  final base =
                                      double.tryParse(
                                        priceController.text.trim(),
                                      ) ??
                                      0.0;
                                  final currentNet = _currentNetPrice();
                                  double nextVal;
                                  switch (nextType) {
                                    case ScholarshipType.fixedPrice:
                                      nextVal = currentNet;
                                    case ScholarshipType.fixedDiscount:
                                      nextVal =
                                          (base - currentNet).clamp(0.0, base);
                                    case ScholarshipType.percent:
                                      nextVal =
                                          ScholarshipCalculator
                                              .computeEffectivePercent(
                                            basePrice: base,
                                            netPrice: currentNet,
                                          );
                                  }
                                  setModalState(() {
                                    scholarshipType = nextType;
                                    scholarshipPercentController.text =
                                        _formatEditableValue(nextType, nextVal);
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (scholarshipType == ScholarshipType.percent)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    const ['100', '75', '50', '25'].map((pct) {
                                      return ChoiceChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text('$pct%'),
                                        selected:
                                            scholarshipPercentController.text
                                                .trim() ==
                                            pct,
                                        onSelected: (_) {
                                          setModalState(() {
                                            scholarshipPercentController.text =
                                                pct;
                                          });
                                        },
                                      );
                                    }).toList(),
                              )
                            else if (scholarshipType ==
                                ScholarshipType.fixedPrice)
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    label: const Text('Gratis (\$ 0)'),
                                    onPressed: () {
                                      setModalState(() {
                                        scholarshipPercentController.text = '0';
                                      });
                                    },
                                  ),
                                  ActionChip(
                                    visualDensity: VisualDensity.compact,
                                    label: const Text('Mitad (50%)'),
                                    onPressed: () {
                                      final base =
                                          double.tryParse(
                                            priceController.text.trim(),
                                          ) ??
                                          0.0;
                                      setModalState(() {
                                        scholarshipPercentController.text =
                                            (base / 2).round().toString();
                                      });
                                    },
                                  ),
                                ],
                              )
                            else
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    const [20000, 30000, 50000].map((disc) {
                                      return ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '-${CopFormatter.format(disc)}',
                                        ),
                                        onPressed: () {
                                          setModalState(() {
                                            scholarshipPercentController.text =
                                                disc.toString();
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: scholarshipPercentController,
                              onChanged: (_) => setModalState(() {}),
                              keyboardType:
                                  scholarshipType == ScholarshipType.percent
                                      ? const TextInputType.numberWithOptions(
                                        decimal: true,
                                      )
                                      : TextInputType.number,
                              inputFormatters: [
                                if (scholarshipType == ScholarshipType.percent)
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,3}([.,]\d{0,2})?$'),
                                  )
                                else
                                  FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: InputDecoration(
                                labelText: switch (scholarshipType) {
                                  ScholarshipType.fixedPrice =>
                                    'Valor final que paga (COP)',
                                  ScholarshipType.fixedDiscount =>
                                    'Descuento fijo (COP)',
                                  ScholarshipType.percent =>
                                    '% Beca (acepta decimales, ej. 18.5)',
                                },
                                prefixText:
                                    scholarshipType == ScholarshipType.percent
                                        ? null
                                        : r'$ ',
                                suffixText:
                                    scholarshipType == ScholarshipType.percent
                                        ? '%'
                                        : null,
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Builder(
                              builder: (_) {
                                final base =
                                    double.tryParse(
                                      priceController.text.trim(),
                                    ) ??
                                    0.0;
                                final net = _currentNetPrice();
                                final discount = (base - net).clamp(0.0, base);
                                final effPct =
                                    ScholarshipCalculator.computeEffectivePercent(
                                      basePrice: base,
                                      netPrice: net,
                                    );
                                return Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    'Base ${CopFormatter.format(base)} • Desc. -${CopFormatter.format(discount)} '
                                    '(${ScholarshipCalculator.formatPercent(effPct)}) → Paga: ${CopFormatter.format(net)}',
                                    style: AppTheme.tabular(
                                      TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children:
                                  ScholarshipReasons.common.map((r) {
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        r,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                      onPressed: () {
                                        setModalState(() {
                                          scholarshipReasonController.text = r;
                                        });
                                      },
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: scholarshipReasonController,
                              decoration: const InputDecoration(
                                labelText: 'Motivo (opcional)',
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                  ),

                  if (!isEditing) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: initialPaymentController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Abono inicial hoy (COP)',
                              prefixText: r'$ ',
                              helperText: 'Pon 0 si queda pendiente',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              initialPaymentController.text =
                                  _currentNetPrice().round().toString();
                            });
                          },
                          child: const Text('Pagó todo'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children:
                          PaymentTransaction.colombianMethods.map((m) {
                            return ChoiceChip(
                              avatar:
                                  isNequiMethod(m)
                                      ? const NequiBrandIcon(size: 16)
                                      : null,
                              label: Text(m),
                              selected: initialPaymentMethod == m,
                              onSelected: (_) {
                                setModalState(() => initialPaymentMethod = m);
                              },
                            );
                          }).toList(),
                    ),

                    const SizedBox(height: 14),
                    const Divider(height: 1),
                    const SizedBox(height: 6),

                    // SECCIÓN 3: Horario semanal fijo
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Asignar horario fijo semanal en la agenda',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        value: addInitialSchedule,
                        onChanged: (val) {
                          setModalState(() => addInitialSchedule = val);
                        },
                      ),
                    ),
                    if (addInitialSchedule)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: c.surfaceSubtle,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.borderSubtle),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (viewModel.classSchedules.isNotEmpty) ...[
                              Text(
                                'Unir a horarios grupales existentes (opcional)',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    viewModel.classSchedules.map((sched) {
                                      final picked = selectedExistingScheduleIds
                                          .contains(sched.id);
                                      return FilterChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${sched.shortDayLabel} ${sched.startTime} • ${sched.roomName}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        selected: picked,
                                        onSelected: (v) {
                                          setModalState(() {
                                            if (v) {
                                              selectedExistingScheduleIds.add(
                                                sched.id,
                                              );
                                            } else {
                                              selectedExistingScheduleIds
                                                  .remove(sched.id);
                                            }
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              const Divider(height: 16),
                            ],
                            Text(
                              'Días de la semana (puedes elegir varios)',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: c.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children:
                                  ScheduleSlot.dayNames.entries.map((entry) {
                                    final selected = selectedDaysOfWeek
                                        .contains(entry.key);
                                    return FilterChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        entry.value,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      selected: selected,
                                      onSelected: (v) {
                                        setModalState(() {
                                          if (v) {
                                            selectedDaysOfWeek.add(entry.key);
                                          } else {
                                            selectedDaysOfWeek.remove(
                                              entry.key,
                                            );
                                          }
                                        });
                                      },
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 10),
                            if (viewModel.rooms.isNotEmpty) ...[
                              Text(
                                'Salón / Sede',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children:
                                    viewModel.rooms.map((r) {
                                      final picked =
                                          selectedScheduleRoomId == r.id ||
                                          scheduleRoomController.text.trim() ==
                                              r.name;
                                      return ChoiceChip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          r.name,
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                          ),
                                        ),
                                        selected: picked,
                                        onSelected: (_) {
                                          setModalState(() {
                                            selectedScheduleRoomId = r.id;
                                            scheduleRoomController.text =
                                                r.name;
                                          });
                                        },
                                      );
                                    }).toList(),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children:
                                  const [
                                    '09:00',
                                    '10:00',
                                    '15:00',
                                    '16:00',
                                    '17:00',
                                    '18:00',
                                  ].map((h) {
                                    return ActionChip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        h,
                                        style: const TextStyle(fontSize: 11.5),
                                      ),
                                      onPressed: () {
                                        setModalState(
                                          () => scheduleTimeController.text = h,
                                        );
                                      },
                                    );
                                  }).toList(),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: scheduleTimeController,
                                    decoration: InputDecoration(
                                      labelText: 'Hora (HH:MM)',
                                      hintText: '16:00',
                                      suffixIcon: IconButton(
                                        tooltip: 'Elegir en reloj',
                                        icon: const Icon(
                                          Icons.access_time_rounded,
                                          size: 20,
                                        ),
                                        onPressed: () async {
                                          final picked = await showTimePicker(
                                            context: context,
                                            initialTime: const TimeOfDay(
                                              hour: 16,
                                              minute: 0,
                                            ),
                                          );
                                          if (picked != null) {
                                            final hh = picked.hour
                                                .toString()
                                                .padLeft(2, '0');
                                            final mm = picked.minute
                                                .toString()
                                                .padLeft(2, '0');
                                            setModalState(() {
                                              scheduleTimeController.text =
                                                  '$hh:$mm';
                                            });
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextField(
                                    controller: scheduleRoomController,
                                    decoration: const InputDecoration(
                                      labelText: 'Salón / Lugar',
                                      hintText: 'Salón 1',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ] else ...[
                    const SizedBox(height: 8),
                    Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Actualizar también el precio y clases del ciclo actual',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: updateActiveCycleOnEdit,
                        onChanged: (val) {
                          setModalState(
                            () => updateActiveCycleOnEdit = val ?? true,
                          );
                        },
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      setModalState(
                        () => showGuardianAndNotes = !showGuardianAndNotes,
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            showGuardianAndNotes
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              showGuardianAndNotes
                                  ? 'Ocultar acudiente y notas pedagógicas'
                                  : 'Agregar acudiente y notas pedagógicas (opcional)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: cs.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child:
                        showGuardianAndNotes
                            ? Column(
                              children: [
                                const SizedBox(height: 8),
                                TextField(
                                  controller: guardianNameController,
                                  textCapitalization: TextCapitalization.words,
                                  decoration: const InputDecoration(
                                    labelText: 'Nombre del acudiente',
                                    hintText: 'Ej. Marcela Gómez (Mamá)',
                                    prefixIcon: Icon(
                                      Icons.family_restroom_rounded,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: guardianPhoneController,
                                  keyboardType: TextInputType.phone,
                                  decoration: const InputDecoration(
                                    labelText: 'Celular acudiente',
                                    prefixIcon: Icon(Icons.phone_outlined),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: notesController,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText:
                                        'Bitácora general (nivel, repertorio, metas)',
                                    prefixIcon: Icon(
                                      Icons.library_music_outlined,
                                    ),
                                  ),
                                ),
                              ],
                            )
                            : const SizedBox.shrink(),
                  ),
                ],
              ),
    );
  }
}
