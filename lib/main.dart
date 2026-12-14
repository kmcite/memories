import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:memories/business/app_lifecycle.dart';
import 'package:memories/business/app_router.dart';
import 'package:memories/business/dark.dart';
import 'package:memories/services/package_info.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/theme.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() async {
  FlutterNativeSplash.preserve(
    widgetsBinding: WidgetsFlutterBinding.ensureInitialized(),
  );

  final packageInfo = await PackageInfo.fromPlatform();
  await LiquidGlassWidgets.initialize();
  runApp(
    LiquidGlassWidgets.wrap(
      brightnessResolver: Theme.maybeBrightnessOf,
      child: ProviderScope(
        overrides: [
          packageInfoProvider.override(packageInfo),
        ],
        child: AppConsumer(),
      ),
    ),
  );
}

class AppConsumer extends Consumer {
  const AppConsumer({super.key});

  @override
  Widget build(BuildContext context) {
    FlutterNativeSplash.remove();
    final dark = darkProvider(context);
    final router = routerProvider(context);
    return MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark.themeMode,
      builder: (context, child) => AppLifecycleObserver(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
