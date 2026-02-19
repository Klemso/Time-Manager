import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/app_config.dart';
import 'core/api/api_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';
import 'core/routes/app_routes.dart';
import 'core/routes/app_router.dart';
import 'core/models/models.dart';
import 'features/authentication/bloc/auth_bloc.dart';
import 'features/authentication/bloc/auth_event.dart';
import 'features/authentication/bloc/auth_state.dart';
import 'features/authentication/repositories/auth_repository.dart';
import 'features/user_management/bloc/user_management_bloc.dart';
import 'features/user_management/repositories/user_management_repository.dart';
import 'features/kpi/bloc/bloc.dart';
import 'features/kpi/repositories/kpi_repository.dart';
import 'features/team_management/bloc/team_management_bloc.dart';
import 'features/team_management/repositories/team_repository.dart';
import 'features/admin_dashboard/bloc/admin_dashboard_bloc.dart';
import 'features/admin_dashboard/repositories/admin_dashboard_repository.dart';
import 'features/time_clock/presentation/bloc/clock_action/clock_action_bloc.dart';
import 'features/time_clock/presentation/bloc/clock_action/clock_action_event.dart';
import 'features/time_clock/presentation/bloc/clock_action/clock_action_state.dart';
import 'features/time_clock/presentation/bloc/clock_history/clock_history_bloc.dart';
import 'features/time_clock/presentation/bloc/clock_history/clock_history_event.dart';
import 'features/time_clock/domain/repositories/i_clock_repository.dart';
import 'features/time_clock/data/repositories/clock_repository_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  usePathUrlStrategy();

  await AppConfig().load();

  await initializeDateFormatting('fr_FR', null);

  final storageService = StorageService.instance;
  final apiService = ApiService(baseUrl: AppConfig().apiUrl);
  final refreshToken = await storageService.getRefreshToken();
  if (refreshToken != null) {
    apiService.setRefreshToken(refreshToken);
  }

  apiService.onTokenRefreshed = (newToken) async {
    final currentRefreshToken = await storageService.getRefreshToken();
    if (currentRefreshToken != null) {
      await storageService.saveTokens(
        AuthTokens(access: newToken, refresh: currentRefreshToken),
      );
    }
  };

  final authRepository = AuthRepository(
    apiService: apiService,
    storageService: storageService,
  );
  final userManagementRepository = UserManagementRepository(
    apiService: apiService,
    storageService: storageService,
  );
  final kpiRepository = KpiRepository(
    apiService: apiService,
    storageService: storageService,
  );
  final teamRepository = TeamRepository(
    apiService: apiService,
    storageService: storageService,
  );
  final adminDashboardRepository = AdminDashboardRepository(
    apiService: apiService,
    storageService: storageService,
  );
  final clockRepository = ClockRepositoryImpl(
    apiService: apiService,
    storageService: storageService,
  );

  final navigatorKey = GlobalKey<NavigatorState>();

  runApp(MyApp(
    apiService: apiService,
    authRepository: authRepository,
    userManagementRepository: userManagementRepository,
    kpiRepository: kpiRepository,
    teamRepository: teamRepository,
    adminDashboardRepository: adminDashboardRepository,
    clockRepository: clockRepository,
    navigatorKey: navigatorKey,
  ));
}

class MyApp extends StatelessWidget {
  final ApiService apiService;
  final AuthRepository authRepository;
  final UserManagementRepository userManagementRepository;
  final KpiRepository kpiRepository;
  final TeamRepository teamRepository;
  final AdminDashboardRepository adminDashboardRepository;
  final IClockRepository clockRepository;
  final GlobalKey<NavigatorState> navigatorKey;

  const MyApp({
    super.key,
    required this.apiService,
    required this.authRepository,
    required this.userManagementRepository,
    required this.kpiRepository,
    required this.teamRepository,
    required this.adminDashboardRepository,
    required this.clockRepository,
    required this.navigatorKey,
  });

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ApiService>.value(
          value: apiService,
        ),
        RepositoryProvider<StorageService>(
          create: (context) => StorageService.instance,
        ),
        RepositoryProvider<UserManagementRepository>.value(
          value: userManagementRepository,
        ),
        RepositoryProvider<TeamRepository>.value(
          value: teamRepository,
        ),
        RepositoryProvider<IClockRepository>.value(
          value: clockRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) {
              final authBloc = AuthBloc(authRepository: authRepository);
              apiService.onTokenExpired = () {
                authBloc.add(TokenExpired());
              };
              authBloc.add(CheckAuthStatus());
              return authBloc;
            },
          ),
          BlocProvider<UserManagementBloc>(
            create: (context) => UserManagementBloc(
              repository: userManagementRepository,
            ),
          ),
          BlocProvider<PersonalKpiBloc>(
            create: (context) => PersonalKpiBloc(
              kpiRepository: kpiRepository,
            ),
          ),
          BlocProvider<TeamKpiBloc>(
            create: (context) => TeamKpiBloc(
              kpiRepository: kpiRepository,
            ),
          ),
          BlocProvider<TeamManagementBloc>(
            create: (context) => TeamManagementBloc(
              repository: teamRepository,
            ),
          ),
          BlocProvider<AdminDashboardBloc>(
            create: (context) => AdminDashboardBloc(
              repository: adminDashboardRepository,
              clockRepository: clockRepository,
            ),
          ),
          BlocProvider<ClockActionBloc>(
            create: (context) {
              final bloc = ClockActionBloc(clockRepository);
              final authState = context.read<AuthBloc>().state;
              if (authState.status == AuthStatus.authenticated &&
                  authState.user != null) {
                bloc.add(LoadCurrentStatus(authState.user!.id));
              }
              return bloc;
            },
          ),
          BlocProvider<ClockHistoryBloc>(
            create: (context) {
              final bloc = ClockHistoryBloc(clockRepository);
              return bloc;
            },
          ),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) {
                return current.status == AuthStatus.initial ||
                    current.status == AuthStatus.error;
              },
              listener: (context, state) {
                context.read<PersonalKpiBloc>().add(const ResetPersonalKpi());
                context.read<TeamKpiBloc>().add(const ResetTeamKpi());
              },
            ),
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) {
                return current.status == AuthStatus.authenticated &&
                    current.user != null &&
                    (previous.status != AuthStatus.authenticated ||
                        previous.user?.id != current.user?.id);
              },
              listener: (context, state) {
                context
                    .read<ClockActionBloc>()
                    .add(LoadCurrentStatus(state.user!.id));

                final now = DateTime.now();
                context.read<ClockHistoryBloc>().add(LoadHistory(
                      userId: state.user!.id,
                      start: DateTime(now.year, now.month, now.day),
                      end: DateTime(now.year, now.month, now.day, 23, 59, 59),
                    ));
              },
            ),
            BlocListener<ClockActionBloc, ClockActionState>(
              listenWhen: (previous, current) => current is ClockActionSuccess,
              listener: (context, state) {
                if (state is ClockActionSuccess) {
                  final user = context.read<AuthBloc>().state.user;
                  if (user != null) {
                    final now = DateTime.now();
                    context.read<ClockHistoryBloc>().add(LoadHistory(
                          userId: user.id,
                          start: DateTime(now.year, now.month, now.day),
                          end: DateTime(
                              now.year, now.month, now.day, 23, 59, 59),
                        ));
                    context
                        .read<ClockActionBloc>()
                        .add(LoadCurrentStatus(user.id));
                  }
                }
              },
            ),
          ],
          child: MaterialApp(
            title: 'Time Manager',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            initialRoute: AppRoutes.home,
            onGenerateRoute: AppRouter.onGenerateRoute,
            navigatorKey: navigatorKey,
            builder: (context, child) {
              return BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  if (state.status == AuthStatus.initial ||
                      state.status == AuthStatus.loading) {
                    return const Scaffold(
                      body: Center(
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  return ScrollConfiguration(
                    behavior: NoGlowBehavior(),
                    child: BlocListener<AuthBloc, AuthState>(
                      listener: (context, state) {
                        if (state.status == AuthStatus.unauthenticated ||
                            state.status == AuthStatus.error) {
                          navigatorKey.currentState?.pushNamedAndRemoveUntil(
                              AppRoutes.login, (route) => false);
                        }
                      },
                      child: child!,
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}