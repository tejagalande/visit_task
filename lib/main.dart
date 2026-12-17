import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/visit_repository.dart';
import 'state/visit_provider.dart';
import 'sync/sync_service.dart';
import 'sync/visit_api.dart';
import 'ui/today_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final repo = SqliteVisitRepository();
        final api = FakeVisitApi();
        return VisitProvider(
          repo,
          (onChanged) =>
              SyncService(repo: repo, api: api, onChanged: onChanged),
        )..init();
      },
      child: MaterialApp(
        title: 'Field Visits',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const TodayScreen(),
      ),
    );
  }
}
