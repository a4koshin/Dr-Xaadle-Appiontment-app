import 'package:dr_xaadle/app/widgets/app_error_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpDialogHost(
    WidgetTester tester, {
    required String rawMessage,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (context, child) {
          return MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return TextButton(
                    onPressed: () {
                      AppErrorDialog.show(
                        context,
                        rawMessage: rawMessage,
                      );
                    },
                    child: const Text('Open error'),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  testWidgets('shows friendly connection copy and retry action', (tester) async {
    await pumpDialogHost(
      tester,
      rawMessage: 'Unable to reach the server. Check your connection.',
    );

    await tester.tap(find.text('Open error'));
    await tester.pumpAndSettle();

    expect(find.text('Connection issue'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);
    expect(find.textContaining('prisma', findRichText: true), findsNothing);
  });

  testWidgets('hides Prisma details behind a load failure title', (tester) async {
    await pumpDialogHost(
      tester,
      rawMessage:
          'Invalid prisma.appointment.findMany() invocation: '
          'column completedAt does not exist',
    );

    await tester.tap(find.text('Open error'));
    await tester.pumpAndSettle();

    expect(find.text('Couldn’t load your data'), findsOneWidget);
    expect(find.textContaining('prisma'), findsNothing);
    expect(find.textContaining('completedAt'), findsNothing);
  });

  testWidgets('Try again pops retry action', (tester) async {
    AppErrorDialogAction? action;

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        minTextAdapt: true,
        builder: (context, child) {
          return MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  return TextButton(
                    onPressed: () async {
                      action = await AppErrorDialog.show(
                        context,
                        rawMessage: 'network error',
                      );
                    },
                    child: const Text('Open error'),
                  );
                },
              ),
            ),
          );
        },
      ),
    );

    await tester.tap(find.text('Open error'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(action, AppErrorDialogAction.retry);
  });
}
