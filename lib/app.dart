import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/workspace/workspace_page.dart';

class JernihApp extends StatelessWidget {
  const JernihApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jernih',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const WorkspacePage(),
    );
  }
}
