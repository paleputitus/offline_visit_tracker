import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:offline_visit_tracker/controllers/visit_controller.dart';
import 'package:offline_visit_tracker/data/internet_monitor.dart';
import 'package:offline_visit_tracker/data/sync_service.dart';
import 'package:offline_visit_tracker/data/visit_database.dart';
import 'package:offline_visit_tracker/data/visit_repository.dart';
import 'package:offline_visit_tracker/screens/log_visit_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class QuietMonitor implements InternetMonitor {
  @override
  Stream<bool> get changes => const Stream.empty();
}

class RecordingController extends VisitController {
  RecordingController()
    : super(
        repository: VisitRepository(VisitDatabase(factory: databaseFactoryFfi)),
        syncService: FakeSyncService(
          VisitDatabase(factory: databaseFactoryFfi),
        ),
        internetMonitor: QuietMonitor(),
      );

  List<String>? saved;

  @override
  Future<void> addVisit(String shopName, String outcome, String notes) async {
    saved = [shopName, outcome, notes];
  }
}

void main() {
  testWidgets('form validates and saves the entered visit', (tester) async {
    final controller = RecordingController();
    await tester.pumpWidget(
      MaterialApp(home: LogVisitScreen(controller: controller)),
    );
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a shop name'), findsOneWidget);
    expect(find.text('Select an outcome'), findsOneWidget);
    expect(controller.saved, isNull);

    await tester.enterText(find.byType(TextFormField).first, 'Corner Shop');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Follow-up needed').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'Return on Friday');
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(controller.saved, [
      'Corner Shop',
      'Follow-up needed',
      'Return on Friday',
    ]);
    controller.dispose();
  });
}
