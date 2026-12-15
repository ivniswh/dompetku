import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/home_shell.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final state = AppState();
  await state.init();
  runApp(ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const DompetkuApp(),
  ));
}

class DompetkuApp extends StatelessWidget {
  const DompetkuApp({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select<AppState, ThemeMode>((s) => s.themeMode);
    return MaterialApp(
      title: 'Dompetku',
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: AppTheme.build(Palette.light),
      darkTheme: AppTheme.build(Palette.dark),
      builder: (ctx, child) {
        final dark = Theme.of(ctx).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: dark ? Palette.dark.surface : Palette.light.surface,
          ),
          child: child!,
        );
      },
      home: const HomeShell(),
    );
  }
}
