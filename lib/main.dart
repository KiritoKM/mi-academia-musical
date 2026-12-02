import 'package:material_ui/material_ui.dart';
import 'data/repositories/music_academy_repository.dart';
import 'data/services/database_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/core/modals/action_modals.dart';
import 'ui/core/widgets/app_loading_screen.dart';
import 'ui/core/widgets/update_banner.dart';
import 'ui/features/dashboard/dashboard_screen.dart';
import 'ui/features/finance/finance_screen.dart';
import 'ui/features/onboarding/guided_tutorial_banner.dart';
import 'ui/features/onboarding/welcome_setup_screen.dart';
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
    return MaterialApp(
      title: 'Mi Academia Musical',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: MainShellScreen(
        viewModel: viewModel,
        updateViewModel: updateViewModel,
      ),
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
    setState(() {
      _selectedIndex = index;
      if (widget.viewModel.isInGuidedTutorial) {
        widget.viewModel.setTutorialStep(index, notify: false);
      }
    });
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

        final titles = [
          widget.viewModel.settings.academyName,
          'Estudiantes y Pagos (${widget.viewModel.filteredStudents.length})',
          'Agenda y Bitácora',
          'Profesores (${widget.viewModel.teachers.length})',
          'Finanzas y Ajustes (COP)',
        ];

        Widget activePage;
        switch (_selectedIndex) {
          case 0:
            activePage = DashboardScreen(
              viewModel: widget.viewModel,
              onNavigateToTab: _setTab,
            );
            break;
          case 1:
            activePage = StudentsScreen(viewModel: widget.viewModel);
            break;
          case 2:
            activePage = ScheduleScreen(viewModel: widget.viewModel);
            break;
          case 3:
            activePage = TeachersScreen(viewModel: widget.viewModel);
            break;
          case 4:
          default:
            activePage = FinanceScreen(
              viewModel: widget.viewModel,
              updateViewModel: _updateViewModel,
            );
            break;
        }

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, _, _) => const Icon(
                            Icons.music_note_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titles[_selectedIndex],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Personalizar Academia y Cuentas de Pago',
                icon: const Icon(Icons.tune_rounded),
                onPressed:
                    () => ActionModals.showAcademySettingsModal(
                      context,
                      viewModel: widget.viewModel,
                    ),
              ),
            ],
          ),
          body: Column(
            children: [
              if (widget.viewModel.isInGuidedTutorial)
                GuidedTutorialBanner(
                  viewModel: widget.viewModel,
                  onSelectTab: _setTab,
                ),
              UpdateBanner(updateViewModel: _updateViewModel),
              Expanded(
                child: RepaintBoundary(child: activePage),
              ),
            ],
          ),
          floatingActionButton:
              (_selectedIndex == 0 || _selectedIndex == 1)
                  ? FloatingActionButton.extended(
                    onPressed:
                        () => ActionModals.showStudentFormModal(
                          context,
                          viewModel: widget.viewModel,
                        ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Nuevo Estudiante'),
                  )
                  : null,
          bottomNavigationBar: NavigationBar(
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
                selectedIcon: Icon(Icons.account_balance_wallet_rounded),
                label: 'Finanzas',
              ),
            ],
          ),
        );
      },
    );
  }
}
