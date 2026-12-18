import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hoodik_app/router.dart';

/// Regression test for hoodik#322: after navigating nested folders A -> B -> C,
/// opening a root-level overlay route (/preview/:fileId) and closing it via
/// either the close button or the Android system back gesture must keep
/// SystemNavigator.setFrameworkHandlesBack enabled so the next system back
/// gesture pops folder C back to folder B instead of minimizing the app.
void main() {
  final rootKey = GlobalKey<NavigatorState>();
  final branchKey = GlobalKey<NavigatorState>();

  GoRouter buildTestRouter() {
    return GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/',
      routes: [
        GoRoute(
          parentNavigatorKey: rootKey,
          path: '/preview/:fileId',
          builder: (context, state) => Scaffold(
            body: Column(
              children: [
                Text('Preview ${state.pathParameters['fileId']}'),
                TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Close Preview'),
                ),
              ],
            ),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(body: shell),
          branches: [
            StatefulShellBranch(
              navigatorKey: branchKey,
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => Scaffold(
                    body: Column(
                      children: [
                        const Text('Folder A'),
                        TextButton(
                          onPressed: () => context.push('/files/b'),
                          child: const Text('Open B'),
                        ),
                      ],
                    ),
                  ),
                ),
                GoRoute(
                  path: '/files/:dirId',
                  builder: (context, state) {
                    final id = state.pathParameters['dirId']!;
                    return Scaffold(
                      body: Column(
                        children: [
                          Text('Folder $id'),
                          if (id == 'b')
                            TextButton(
                              onPressed: () => context.push('/files/c'),
                              child: const Text('Open C'),
                            ),
                          if (id == 'c')
                            TextButton(
                              onPressed: () => context.push('/preview/file-1'),
                              child: const Text('Open Preview'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  for (final closeViaBackGesture in [false, true]) {
    final mode = closeViaBackGesture ? 'system back gesture' : 'X button';
    testWidgets(
      'A -> B -> C -> preview -> close via $mode -> system back returns to B',
      (tester) async {
        final frameworkHandlesBackCalls = <bool>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, (call) async {
              if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
                frameworkHandlesBackCalls.add(call.arguments as bool);
              }
              return null;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        final router = buildTestRouter();
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            onNavigationNotification: (notification) =>
                handleNavigationNotification(router, notification),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Folder A'), findsOneWidget);

        // Navigate A -> B -> C
        await tester.tap(find.text('Open B'));
        await tester.pumpAndSettle();
        expect(find.text('Folder b'), findsOneWidget);

        await tester.tap(find.text('Open C'));
        await tester.pumpAndSettle();
        expect(find.text('Folder c'), findsOneWidget);
        expect(frameworkHandlesBackCalls.last, isTrue);

        // Open file preview in C (root-level overlay route)
        await tester.tap(find.text('Open Preview'));
        await tester.pumpAndSettle();
        expect(find.text('Preview file-1'), findsOneWidget);
        expect(frameworkHandlesBackCalls.last, isTrue);

        // Close preview via X button or system back gesture
        frameworkHandlesBackCalls.clear();
        if (closeViaBackGesture) {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.text('Close Preview'));
        }
        await tester.pumpAndSettle();

        // Back in Folder C: framework MUST still report it handles back.
        expect(find.text('Folder c'), findsOneWidget);
        expect(frameworkHandlesBackCalls, isNotEmpty);
        expect(frameworkHandlesBackCalls.last, isTrue);

        // Next system back gesture must pop C -> B (not minimize app).
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Folder b'), findsOneWidget);
        expect(frameworkHandlesBackCalls.last, isTrue);

        // Next system back gesture pops B -> A and releases back to OS.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Folder A'), findsOneWidget);
        expect(frameworkHandlesBackCalls.last, isFalse);
      },
    );
  }
}
