import 'package:material_ui/material_ui.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../active_tests/active_tests_screen.dart';
import '../developer/developer_screen.dart';
import '../discover/discover_screen.dart';
import '../report/report_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: Theme.of(context).dividerColor),
        ),
      ),
      body: SafeArea(
        child: IndexedStack(
          index: app.tab,
          children: const [
            DiscoverScreen(),
            ActiveTestsScreen(),
            DeveloperScreen(),
            ReportScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: app.tab,
        onDestinationSelected: app.goTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.search),
            label: context.t('nav.discover'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.fact_check_outlined),
            label: context.t('nav.active'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.code),
            label: context.t('nav.developer'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.description_outlined),
            label: context.t('nav.report'),
          ),
        ],
      ),
    );
  }
}
