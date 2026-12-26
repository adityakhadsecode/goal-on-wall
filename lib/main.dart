import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

import 'providers/calendars_model.dart';
import 'providers/settings_model.dart';
import 'screens/shell.dart';
import 'services/background_task.dart';
import 'services/home_widget.dart';
import 'services/wallpaper_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Smoother scrolling when touch and display run at different rates.
  GestureBinding.instance.resamplingEnabled = true;
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Archivo',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final settings = SettingsModel();
  final calendars = CalendarsModel();
  // Loaded before the first frame, so the wall is never the wrong colour.
  await Future.wait([settings.load(), calendars.load()]);

  if (WallpaperService.canSetWallpaper) {
    // A phone where scheduling fails still has a working app.
    try {
      await Workmanager().initialize(callbackDispatcher);
      if (settings.dailyRefresh) await DailyRefresh.start();
    } catch (e) {
      debugPrint('Could not schedule the daily refresh: $e');
    }
    HomeWidget(settings: settings, calendars: calendars).start();
  }

  runApp(GoalOnWallApp(settings: settings, calendars: calendars));
}

class GoalOnWallApp extends StatelessWidget {
  const GoalOnWallApp({
    super.key,
    required this.settings,
    required this.calendars,
  });

  final SettingsModel settings;
  final CalendarsModel calendars;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: calendars),
    ],
    child: Consumer<SettingsModel>(
      builder: (context, settings, _) => MaterialApp(
        title: 'Goal on Wall',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(settings.paint, Brightness.light),
        darkTheme: buildTheme(settings.paint, Brightness.dark),
        themeMode: settings.appearance,
        home: const Shell(),
      ),
    ),
  );
}
