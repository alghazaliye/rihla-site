import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/security/secure_session_store.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/hayya_repository.dart';
import 'domain/models/core_models.dart';
import 'presentation/router/app_router.dart';
import 'presentation/state/app_controller.dart';
import 'presentation/state/booking_flow_controller.dart';
import 'presentation/widgets/common_states.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = SecureSessionStore();
  final api = ApiClient(storage: storage);
  final repository = HayyaRepository(api: api, storage: storage);
  final appController = AppController(repository: repository, storage: storage);
  final bookingFlowController = BookingFlowController(repository: repository);
  runApp(
    HayyaNsafferApp(
      appController: appController,
      bookingFlowController: bookingFlowController,
    ),
  );
}

class HayyaNsafferApp extends StatefulWidget {
  const HayyaNsafferApp({
    super.key,
    required this.appController,
    required this.bookingFlowController,
  });

  final AppController appController;
  final BookingFlowController bookingFlowController;

  @override
  State<HayyaNsafferApp> createState() => _HayyaNsafferAppState();
}

class _HayyaNsafferAppState extends State<HayyaNsafferApp> {
  late final _router = buildAppRouter(
    widget.appController,
    widget.bookingFlowController,
  );

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: widget.appController),
        ChangeNotifierProvider.value(value: widget.bookingFlowController),
      ],
      child: Consumer<AppController>(
        builder: (context, app, _) {
          final locale = Locale(app.language.code);
          final themeMode = switch (app.themeSetting) {
            AppThemeSetting.light => ThemeMode.light,
            AppThemeSetting.dark => ThemeMode.dark,
            AppThemeSetting.system => ThemeMode.system,
          };
          return MaterialApp.router(
            title: app.isArabic
                ? (app.appSettings.appName.isNotEmpty
                      ? app.appSettings.appName
                      : 'هيّا نسافر')
                : 'HAYYA NSAFFER',
            debugShowCheckedModeBanner: false,
            locale: locale,
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.light(
              primaryHex: app.appSettings.primaryColor,
              secondaryHex: app.appSettings.secondaryColor,
              backgroundHex: app.appSettings.backgroundColor,
            ),
            darkTheme: AppTheme.dark(
              primaryHex: app.appSettings.primaryColor,
              secondaryHex: app.appSettings.secondaryColor,
            ),
            themeMode: themeMode,
            routerConfig: _router,
            builder: (context, child) {
              return Column(
                children: [
                  if (app.isOffline)
                    SafeArea(
                      bottom: false,
                      child: OfflineBanner(
                        message: app.isArabic
                            ? 'انقطع الاتصال بالإنترنت — تحقق من الشبكة.'
                            : 'You are offline — check your connection.',
                      ),
                    ),
                  Expanded(child: child ?? const SizedBox.shrink()),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
