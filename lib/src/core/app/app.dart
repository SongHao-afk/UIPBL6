import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../common/theme/app_theme.dart';
import '../config/settings_cubit.dart';
import '../di/injection.dart';
import '../router/app_router.dart';
import '../../module/phishing/cubit/scan_cubit.dart';
import '../../module/phishing/cubit/scan_state.dart';
import '../../module/phishing/cubit/history_cubit.dart';
import '../../module/phishing/cubit/server_status_cubit.dart';
import '../../module/phishing/presentation/pages/phishing_home_page.dart';
import '../../module/phishing/presentation/pages/scan_history_page.dart';
import '../../module/phishing/presentation/pages/phishing_settings_page.dart';

class UPigApp extends StatelessWidget {
  const UPigApp({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => locator<SettingsCubit>()),
      BlocProvider(create: (_) => locator<ScanCubit>()),
      BlocProvider(create: (_) => locator<HistoryCubit>()..load()),
      BlocProvider(create: (_) => locator<ServerStatusCubit>()..refresh()),
    ],
    child: BlocBuilder<SettingsCubit, SettingsState>(
      buildWhen: (a, b) => a.theme != b.theme,
      builder: (context, settings) => MaterialApp(
        title: 'U-PIGG',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.theme,
        home: const _AppShell(),
      ),
    ),
  );
}

class _NavigationCubit extends Cubit<int> {
  _NavigationCubit() : super(0);
  void select(int index) => emit(index);
}

class _AppShell extends StatefulWidget {
  const _AppShell();
  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WidgetsBindingObserver {
  final _navigation = _NavigationCubit();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      context.read<ScanCubit>().stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _navigation.close();
    super.dispose();
  }

  void _select(int index) {
    if (index == _navigation.state) return;
    if (index != 0) context.read<ScanCubit>().stop();
    if (index == 1) context.read<HistoryCubit>().load();
    _navigation.select(index);
  }

  @override
  Widget build(BuildContext context) => MultiBlocListener(
    listeners: [
      BlocListener<ScanCubit, ScanState>(
        listenWhen: (a, b) =>
            a.phase != b.phase && b.phase == ScanPhase.success,
        listener: (context, state) async {
          context.read<HistoryCubit>().load();
          final scan = context.read<ScanCubit>();
          await Navigator.of(context).push(
            AppRouter.result(state.result!, state.type, notice: state.notice),
          );
          if (!scan.isClosed) scan.reset();
        },
      ),
    ],
    child: BlocBuilder<_NavigationCubit, int>(
      bloc: _navigation,
      builder: (context, index) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final pages = [
            PhishingHomePage(onOpenSettings: () => _select(2)),
            ScanHistoryPage(onScan: () => _select(0)),
            const PhishingSettingsPage(),
          ];
          final content = IndexedStack(index: index, children: pages);
          return Scaffold(
            body: SafeArea(
              child: wide
                  ? Row(
                      children: [
                        NavigationRail(
                          selectedIndex: index,
                          onDestinationSelected: _select,
                          labelType: NavigationRailLabelType.all,
                          leading: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Icon(
                              Icons.security,
                              color: Theme.of(context).colorScheme.primary,
                              size: 32,
                            ),
                          ),
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.radar),
                              label: Text('Quét'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.history),
                              label: Text('Lịch sử'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.tune),
                              label: Text('Cài đặt'),
                            ),
                          ],
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: content),
                      ],
                    )
                  : content,
            ),
            bottomNavigationBar: wide
                ? null
                : NavigationBar(
                    selectedIndex: index,
                    onDestinationSelected: _select,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.radar_outlined),
                        selectedIcon: Icon(Icons.radar),
                        label: 'Quét',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.history_outlined),
                        selectedIcon: Icon(Icons.history),
                        label: 'Lịch sử',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune),
                        label: 'Cài đặt',
                      ),
                    ],
                  ),
          );
        },
      ),
    ),
  );
}
