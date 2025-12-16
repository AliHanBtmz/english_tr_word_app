// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import 'src/data/db_service.dart';
import 'src/presentation/screens/word_list_screen.dart';
import 'src/core/theme/app_theme.dart';
import 'src/core/theme/theme_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DBService.instance.init();
  await ThemeManager.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.instance,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'English Words',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          home: const WordListScreen(),
        );
      },
    );
  }
}


