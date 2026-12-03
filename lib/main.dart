import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'data/repositories/music_academy_repository.dart';
import 'data/services/database_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/core/modals/action_modals.dart';
import 'ui/core/modals/global_search_sheet.dart';
import 'ui/core/widgets/app_loading_screen.dart';
import 'ui/core/widgets/update_banner.dart';
import 'ui/features/dashboard/dashboard_screen.dart';
import 'ui/features/finance/finance_screen.dart';
import 'ui/features/onboarding/guided_tutorial_banner.dart';
import 'ui/features/onboarding/welcome_setup_screen.dart';
import 'ui/features/schedule/schedule_modals.dart';
import 'ui/features/schedule/schedule_screen.dart';
import 'ui/features/students/students_screen.dart';
import 'ui/features/teachers/teachers_screen.dart';
import 'ui/view_models/app_view_model.dart';
import 'ui/view_models/update_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final databaseService = DatabaseService();
  final repository = MusicAcademyRepository(databaseService: databaseService);
  final viewModel = AppViewModel(repository: repository)..loadAll();
  final updateViewModel = UpdateViewModel();

  runApp(
    MusicAcademyApp(viewModel: viewModel, updateViewModel: updateViewModel),
  );
}

class MusicAcademyApp extends StatelessWidget {
  const MusicAcademyApp({
    super.key,
    required this.viewModel,
    this.updateViewModel,
  });

  final AppViewModel viewModel;
  final UpdateViewModel? updateViewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        return MaterialApp(
          title: 'Mi Academia Musical',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: AppTheme.parseThemeMode(viewModel.settings.themeMode),
          home: MainShellScreen(
            viewModel: viewModel,
            updateViewModel: updateViewModel,
          ),
        );
      },
    );
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({
    super.key,
    required this.viewModel,
    this.updateViewModel,
  });

  final AppViewModel viewModel;
  final UpdateViewModel? updateViewModel;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  bool _isFabExtended = true;
  late final UpdateViewModel _updateViewModel;
  late final bool _ownsUpdateViewModel;

  @override
  void initState() {
    super.initState();
    _ownsUpdateViewModel = widget.updateViewModel == null;
    _updateViewModel = widget.updateViewModel ?? UpdateViewModel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateViewModel.initializeAndCheckSilently();
    });
  }

  @override
  void dispose() {
    if (_ownsUpdateViewModel) {
      _updateViewModel.dispose();
    }
    super.dispose();
  }

  void _setTab(int index) {
    FocusScope.of(context).unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      _selectedIndex = index;
      _isFabExtended = true;
      if (widget.viewModel.isInGuidedTutorial) {
        widget.viewModel.setTutorialStep(index, notify: false);
      }
    });
  }

  Widget _buildContextualFab(BuildContext context) {
    final (IconData icon, String label, VoidCallback onPressed) =
        switch (_selectedIndex) {
          2 => (
            Icons.add_alarm_rounded,
            'Agendar Horario',
            () => ScheduleModals.showClassScheduleFormModal(
              context,
              viewModel: widget.viewModel,
            ),
          ),
          3 => (
            Icons.person_add_alt_1_rounded,
            'Agregar Profe',
            () => TeachersScreen.showTeacherFormModal(
              context,
              viewModel: widget.viewModel,
            ),
          ),
          4 => (
            Icons.add_card_rounded,
            'Movimiento',
            () => FinanceScreen.showMovementModal(
              context,
              viewModel: widget.viewModel,
            ),
          ),
          _ => (
            Icons.person_add_alt_1_rounded,
            'Nuevo Estudiante',
            () => ActionModals.showStudentFormModal(
              context,
              viewModel: widget.viewModel,
            ),
          ),
        };

    return FloatingActionButton.extended(
      isExtended: _isFabExtended,
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (widget.viewModel.isLoading) {
          return AppLoadingScreen(
            academyName: widget.viewModel.settings.academyName,
          );
        }

        if (widget.viewModel.needsInitialSetup) {
          return WelcomeSetupScreen(viewModel: widget.viewModel);
        }

        final c = context.academyColors;
        final titles = [
          widget.viewModel.settings.academyName,
          'Estudiantes (${widget.viewModel.filteredStudents.length})',
          'Agenda y Bitácora',
          'Profesores (${widget.viewModel.teachers.length})',
          'Finanzas (COP)',
        ];

        final Widget activePage = switch (_selectedIndex) {
          0 => DashboardScreen(
            key: const ValueKey('tab_0'),
            viewModel: widget.viewModel,
            onNavigateToTab: _setTab,
          ),
          1 => StudentsScreen(
            key: const ValueKey('tab_1'),
            viewModel: widget.viewModel,
          ),
          2 => ScheduleScreen(
            key: const ValueKey('tab_2'),
            viewModel: widget.viewModel,
          ),
          3 => TeachersScreen(
            key: const ValueKey('tab_3'),
            viewModel: widget.viewModel,
          ),
          _ => FinanceScreen(
            key: const ValueKey('tab_4'),
            viewModel: widget.viewModel,
            updateViewModel: _updateViewModel,
          ),
        };

        final disableAnimations = MediaQuery.of(context).disableAnimations;

        final contentColumn = Column(
          children: [
            if (widget.viewModel.isInGuidedTutorial)
              GuidedTutorialBanner(
                viewModel: widget.viewModel,
                onSelectTab: _setTab,
              ),
            UpdateBanner(updateViewModel: _updateViewModel),
            Expanded(
              child: NotificationListener<UserScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.axis == Axis.vertical) {
                    if (notification.direction == ScrollDirection.reverse &&
                        _isFabExtended) {
                      setState(() => _isFabExtended = false);
                    } else if (notification.direction ==
                            ScrollDirection.forward &&
                        !_isFabExtended) {
                      setState(() => _isFabExtended = true);
                    }
                  }
                  return false;
                },
                child: AnimatedSwitcher(
                  duration:
                      disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                  child: RepaintBoundary(
                    key: ValueKey('tab_$_selectedIndex'),
                    child: activePage,
                  ),
                ),
              ),
            ),
          ],
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 600;
            return Scaffold(
          appBar: AppBar(
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: c.borderSubtle),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, _, _) => Icon(
                            Icons.music_note_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titles[_selectedIndex],
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Buscar en la academia',
                icon: const Icon(Icons.search_rounded),
                onPressed:
                    () => GlobalSearchSheet.show(
                      context,
                      viewModel: widget.viewModel,
                      onSelectTab: _setTab,
                    ),
              ),
              IconButton(
                tooltip: 'Personalizar Academia y Tema',
                icon: const Icon(Icons.tune_rounded),
                onPressed:
                    () => ActionModals.showAcademySettingsModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
            ],
          ),
          body:
              isWide
                  ? Row(
                    children: [
                      NavigationRail(
                        selectedIndex: _selectedIndex,
                        onDestinationSelected: _setTab,
                        labelType: NavigationRailLabelType.all,
                        destinations: const [
                          NavigationRailDestination(
                            icon: Icon(Icons.dashboard_outlined),
                            selectedIcon: Icon(Icons.dashboard_rounded),
                            label: Text('Inicio'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.people_outline_rounded),
                            selectedIcon: Icon(Icons.people_rounded),
                            label: Text('Alumnos'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.calendar_month_outlined),
                            selectedIcon: Icon(Icons.calendar_month_rounded),
                            label: Text('Agenda'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.school_outlined),
                            selectedIcon: Icon(Icons.school_rounded),
                            label: Text('Profes'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(Icons.account_balance_wallet_outlined),
                            selectedIcon: Icon(
                              Icons.account_balance_wallet_rounded,
                            ),
                            label: Text('Finanzas'),
                          ),
                        ],
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(child: contentColumn),
                    ],
                  )
                  : contentColumn,
          floatingActionButton: _buildContextualFab(context),
          bottomNavigationBar:
              isWide
                  ? null
                  : DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: c.borderSubtle)),
                    ),
                    child: NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: _setTab,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.dashboard_outlined),
                          selectedIcon: Icon(Icons.dashboard_rounded),
                          label: 'Inicio',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.people_outline_rounded),
                          selectedIcon: Icon(Icons.people_rounded),
                          label: 'Alumnos',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.calendar_month_outlined),
                          selectedIcon: Icon(Icons.calendar_month_rounded),
                          label: 'Agenda',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.school_outlined),
                          selectedIcon: Icon(Icons.school_rounded),
                          label: 'Profes',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.account_balance_wallet_outlined),
                          selectedIcon: Icon(
                            Icons.account_balance_wallet_rounded,
                          ),
                          label: 'Finanzas',
                        ),
                      ],
                    ),
                  ),
            );
          },
        );
      },
    );
  }
}
