import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/router/app_router.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_theme.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: WeatherInsightApp()));
}

class WeatherInsightApp extends StatelessWidget {
  const WeatherInsightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'WeatherInsight',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            final container = ProviderScope.containerOf(context);
            if (constraints.maxWidth > AppDimensions.maxWidth) {
              return _WeatherRulesLifecycle(
                container: container,
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: AppDimensions.maxWidth),
                    child: child,
                  ),
                ),
              );
            }
            return _WeatherRulesLifecycle(container: container, child: child);
          },
        );
      },
    );
  }
}

class _WeatherRulesLifecycle extends StatefulWidget {
  const _WeatherRulesLifecycle({required this.container, required this.child});

  final ProviderContainer container;
  final Widget child;

  @override
  State<_WeatherRulesLifecycle> createState() => _WeatherRulesLifecycleState();
}

class _WeatherRulesLifecycleState extends State<_WeatherRulesLifecycle>
    with WidgetsBindingObserver {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(
      () => widget.container.read(weatherRulesProvider.notifier).refresh(),
    );
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      widget.container.read(weatherRulesProvider.notifier).refresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.container.read(weatherRulesProvider.notifier).refresh();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
