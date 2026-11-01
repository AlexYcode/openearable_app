import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_earable_flutter/open_earable_flutter.dart';
import 'package:open_wearable/apps/widgets/app_compatibility.dart';
import 'package:open_wearable/apps/widgets/select_earable_view.dart';
import 'package:open_wearable/view_models/sensor_configuration_provider.dart';
import 'package:open_wearable/view_models/wearables_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('context launch receives only eligible companion wearables',
      (tester) async {
    final selected = _FakeWearable('TestPrimary');
    final companion = _FakeWearable('TestCompanion');
    final missingCapability = _FakeWearable('TestUnavailable');
    final unsupported = _FakeWearable('OtherDevice');
    for (final wearable in [selected, companion, unsupported]) {
      wearable.registerCapability<_AppCapability>(const _AppCapability());
    }
    final configuration = _FakeConfigurationProvider();
    final wearables = WearablesProvider();
    addTearDown(wearables.dispose);
    wearables.wearables.addAll([
      selected,
      companion,
      missingCapability,
      unsupported,
    ]);
    wearables.sensorConfigurationProviders[selected] = configuration;
    var legacyCalled = false;
    Wearable? launchedWearable;
    List<Wearable>? launchedCompanions;
    SensorConfigurationProvider? launchedConfiguration;

    await tester.pumpWidget(
      ChangeNotifierProvider<WearablesProvider>.value(
        value: wearables,
        child: MaterialApp(
          home: SelectEarableView(
            supportedDevicePrefixes: const ['Test'],
            requiredCapabilities: [
              WearableCapabilityRequirement.capability<_AppCapability>(
                label: 'app capability',
              ),
            ],
            startApp: (_, __) async {
              legacyCalled = true;
              return const Text('Legacy app');
            },
            startAppWithContext: (wearable, companions, config) async {
              launchedWearable = wearable;
              launchedCompanions = companions;
              launchedConfiguration = config;
              return const Text('Context app');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Missing app capability'), findsOneWidget);
    expect(find.text('OtherDevice'), findsNothing);

    await tester.tap(find.text('TestPrimary'));
    await tester.pump();
    await tester.tap(find.text('Start App'));
    await tester.pumpAndSettle();

    expect(launchedWearable, same(selected));
    expect(launchedCompanions, [selected, companion]);
    expect(launchedConfiguration, same(configuration));
    expect(legacyCalled, isFalse);
    expect(find.text('Context app'), findsOneWidget);
  });

  testWidgets('legacy launch still receives the selected device configuration',
      (tester) async {
    final selected = _FakeWearable('TestPrimary');
    final configuration = _FakeConfigurationProvider();
    final wearables = WearablesProvider();
    addTearDown(wearables.dispose);
    wearables.wearables.add(selected);
    wearables.sensorConfigurationProviders[selected] = configuration;
    Wearable? launchedWearable;
    SensorConfigurationProvider? launchedConfiguration;

    await tester.pumpWidget(
      ChangeNotifierProvider<WearablesProvider>.value(
        value: wearables,
        child: MaterialApp(
          home: SelectEarableView(
            startApp: (wearable, config) async {
              launchedWearable = wearable;
              launchedConfiguration = config;
              return const Text('Legacy app');
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('TestPrimary'));
    await tester.pump();
    await tester.tap(find.text('Start App'));
    await tester.pumpAndSettle();

    expect(launchedWearable, same(selected));
    expect(launchedConfiguration, same(configuration));
    expect(find.text('Legacy app'), findsOneWidget);
  });
}

class _FakeWearable extends Wearable {
  _FakeWearable(String name)
      : super(name: name, disconnectNotifier: WearableDisconnectNotifier());

  @override
  String get deviceId => 'id-$name';

  @override
  Future<void> disconnect() async {}
}

class _AppCapability {
  const _AppCapability();
}

class _FakeConfigurationProvider extends ChangeNotifier
    implements SensorConfigurationProvider {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
