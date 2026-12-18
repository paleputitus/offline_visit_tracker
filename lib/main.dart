import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'controllers/visit_controller.dart';
import 'data/internet_monitor.dart';
import 'data/sync_service.dart';
import 'data/visit_database.dart';
import 'data/visit_repository.dart';
import 'screens/today_visits_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = VisitDatabase();
  final controller = VisitController(
    repository: VisitRepository(database),
    syncService: FakeSyncService(database),
    internetMonitor: DeviceInternetMonitor(),
  );
  runApp(VisitTrackerApp(controller: controller));
}

class VisitTrackerApp extends StatefulWidget {
  const VisitTrackerApp({super.key, required this.controller});

  final VisitController controller;

  @override
  State<VisitTrackerApp> createState() => _VisitTrackerAppState();
}

class _VisitTrackerAppState extends State<VisitTrackerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.controller.start());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.controller.resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline Visit Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff176b62)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: TodayVisitsScreen(controller: widget.controller),
    );
  }
}
