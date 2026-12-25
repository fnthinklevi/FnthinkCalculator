import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fnthink_calculator/core/utils/date_calc.dart';
import 'package:fnthink_calculator/features/multifunction/time/time_history.dart';
import 'package:fnthink_calculator/features/multifunction/time/time_tool_pages.dart';
import 'package:fnthink_calculator/features/multifunction/time/time_widgets.dart';
import 'package:fnthink_calculator/theme/app_theme.dart';
import 'package:fnthink_calculator/theme/tokens.dart';

Widget harness(Widget page) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    supportedLocales: const [Locale('zh', 'CN')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(Brightness.light),
    home: page,
  );
}

void configureSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

String valueOf(WidgetTester tester, String key) {
  final text = tester.widget<Text>(find.byKey(Key(key)));
  return text.data ??
      text.textSpan?.toPlainText(includePlaceholders: false) ??
      '';
}

String displayPart(WidgetTester tester, String segment) {
  final text = find.descendant(
    of: find.byKey(Key('duration-display-$segment')),
    matching: find.byType(Text),
  );
  return tester.widget<Text>(text).data!;
}

String durationDisplay(WidgetTester tester) {
  final single = find.byKey(const Key('duration-calc-display'));
  if (single.evaluate().isNotEmpty) {
    return tester.widget<Text>(single).data!;
  }
  final sign = find.byKey(const Key('duration-display-sign'));
  final prefix = sign.evaluate().isEmpty ? '' : '-';
  return '$prefix${displayPart(tester, 'hours')}:'
      '${displayPart(tester, 'minutes')}:${displayPart(tester, 'seconds')}';
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
  await tester.pump();
}

Future<void> tapDigits(WidgetTester tester, String digits) async {
  for (final ch in digits.split('')) {
    await tapKey(tester, 'duration-key-$ch');
  }
}

Future<void> enterDuration(WidgetTester tester, int h, int m, int s) async {
  await tapKey(tester, 'duration-display-hours');
  await tapDigits(tester, h.toString());
  await tapKey(tester, 'duration-display-minutes');
  await tapDigits(tester, m.toString());
  await tapKey(tester, 'duration-display-seconds');
  await tapDigits(tester, s.toString());
}

Future<void> tapExpressionAt(
  WidgetTester tester,
  Offset Function(RenderParagraph render) localPoint,
) async {
  final expression = find.byKey(const Key('duration-calc-expression'));
  await tester.ensureVisible(expression);
  await tester.pump();

  final scrollable = find
      .ancestor(of: expression, matching: find.byType(Scrollable))
      .first;
  final position = tester.state<ScrollableState>(scrollable).position;
  final viewportRect = tester.getRect(scrollable);

  Offset globalPoint(RenderParagraph render) =>
      render.localToGlobal(localPoint(render));

  var render = tester.renderObject<RenderParagraph>(expression);
  var point = globalPoint(render);
  if (point.dx < viewportRect.left + 4 || point.dx > viewportRect.right - 4) {
    final target =
        (position.pixels +
                (point.dx - (viewportRect.left + viewportRect.width / 2)))
            .clamp(0.0, position.maxScrollExtent);
    position.jumpTo(target);
    await tester.pump();
    render = tester.renderObject<RenderParagraph>(expression);
    point = globalPoint(render);
  }
  await tester.tapAt(point);
  await tester.pump();
  await tester.pump();
}

/// 点击算式中第 [charIndex] 个字符（从 0 开始的字符下标）的中心位置。
Future<void> tapExpressionChar(WidgetTester tester, int charIndex) {
  return tapExpressionAt(tester, (render) {
    final a = render
        .getOffsetForCaret(TextPosition(offset: charIndex), Rect.zero)
        .dx;
    final b = render
        .getOffsetForCaret(TextPosition(offset: charIndex + 1), Rect.zero)
        .dx;
    return Offset((a + b) / 2, render.size.height / 2);
  });
}

/// 点击算式中第 [caretOffset] 个光标位置，用于精确落入空格或末尾间隙。
Future<void> tapExpressionCaretAt(WidgetTester tester, int caretOffset) {
  return tapExpressionAt(tester, (render) {
    final x = render
        .getOffsetForCaret(TextPosition(offset: caretOffset), Rect.zero)
        .dx;
    return Offset(x + 0.5, render.size.height / 2);
  });
}

Color? expressionLeafColor(WidgetTester tester, String leafText) {
  final text = tester.widget<Text>(
    find.byKey(const Key('duration-calc-expression')),
  );
  Color? found;
  void visit(InlineSpan span) {
    if (span is TextSpan) {
      if (span.text == leafText) found = span.style?.color;
      span.children?.forEach(visit);
    }
  }

  visit(text.textSpan!);
  return found;
}

void main() {
  testWidgets('日期差默认同一天并支持包含起始日', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const DateDifferencePage()));
    expect(find.text('日期差'), findsOneWidget);
    expect(valueOf(tester, 'date-diff-parts'), '0 天');
    expect(valueOf(tester, 'date-diff-total-days'), '0 天');

    await tapKey(tester, 'date-diff-include-start');
    expect(valueOf(tester, 'date-diff-total-days'), '1 天');
  });

  testWidgets('日期推算默认加一天并支持预设', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const DateAddPage()));

    final today = dateOnly(DateTime.now());
    expect(
      valueOf(tester, 'date-add-result-date'),
      formatDate(addDays(today, 1)),
    );

    await tapKey(tester, 'date-add-preset-1y');
    expect(
      valueOf(tester, 'date-add-result-date'),
      formatDate(addYearsClamped(today, 1)),
    );
  });

  testWidgets('时分秒键盘、冒号、60进制与进位开关', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));
    expect(durationDisplay(tester), '00:00:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:00:00');

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    expect(durationDisplay(tester), '01:30:00');

    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-4');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '00:45:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '02:15:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:15:00');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-subtract');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-4');
    await tapKey(tester, 'duration-key-5');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:45:00');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-4');
    expect(durationDisplay(tester), '24:00:00');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '25:00:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 25:00:00');

    await tapKey(tester, 'duration-carry-0');
    expect(durationDisplay(tester), '1天 01:00:00');
    await tapKey(tester, 'duration-carry-1');
    expect(durationDisplay(tester), '25:00:00');
  });

  testWidgets('时差计算为独立页', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeDifferencePage()));

    expect(find.byKey(const Key('time-difference-page')), findsOneWidget);
    expect(find.text('时差计算'), findsOneWidget);
    expect(valueOf(tester, 'time-diff-result'), '09:00:00');
    expect(find.byKey(const Key('duration-key-7')), findsNothing);
  });

  testWidgets('时长键盘只有一个退格键且逐次删除', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));
    expect(find.byKey(const Key('duration-key-backspace')), findsOneWidget);
    expect(find.byKey(const Key('duration-key-undo')), findsNothing);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);

    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '00:25:00');

    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '00:02:00');
    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '00:00:00');
    expect(valueOf(tester, 'duration-calc-expression'), '32:00:00 + 00:00:00');
  });

  testWidgets('连续公式按左到右累计', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    // 12:00 +
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-add');

    // 12:01 +
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-add');

    // 13:01 =
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-equals');

    expect(
      valueOf(tester, 'duration-calc-expression'),
      '12:00:00 + 12:01:00 + 13:01:00 =',
    );
    expect(durationDisplay(tester), '37:02:00');

    await tapKey(tester, 'duration-carry-0');
    expect(durationDisplay(tester), '1天 13:02:00');
    await tapKey(tester, 'duration-carry-1');
    expect(durationDisplay(tester), '37:02:00');

    // 结果后继续累计：37:02 + 0:59 = 38:01
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    await tapKey(tester, 'duration-key-9');
    await tapKey(tester, 'duration-key-equals');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '37:02:00 + 00:59:00 =',
    );
    expect(durationDisplay(tester), '38:01:00');
  });

  testWidgets('时长键盘四列五行与末行等宽键', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    final firstRow = [
      tester.getCenter(find.byKey(const Key('duration-key-clear'))),
      tester.getCenter(find.byKey(const Key('duration-key-00'))),
      tester.getCenter(find.byKey(const Key('duration-key-sign'))),
      tester.getCenter(find.byKey(const Key('duration-key-backspace'))),
    ];
    for (var index = 1; index < firstRow.length; index++) {
      expect(
        firstRow[index].dx,
        greaterThan(firstRow[index - 1].dx),
        reason: '第一行顺序应为 C / 00 / ± / ⌫',
      );
    }

    final gap = CalcSpacing.keyGap;
    final seven = tester.getSize(find.byKey(const Key('duration-key-7')));
    final zero = tester.getSize(find.byKey(const Key('duration-key-0')));
    final colon = tester.getSize(find.byKey(const Key('duration-key-colon')));
    final subtract = tester.getSize(
      find.byKey(const Key('duration-key-subtract')),
    );
    final equals = tester.getSize(find.byKey(const Key('duration-key-equals')));

    // 末行 0 / : / − / = 四个等宽圆键同一行，等于号不再跨整行。
    final bottomRow = [
      tester.getCenter(find.byKey(const Key('duration-key-0'))),
      tester.getCenter(find.byKey(const Key('duration-key-colon'))),
      tester.getCenter(find.byKey(const Key('duration-key-subtract'))),
      tester.getCenter(find.byKey(const Key('duration-key-equals'))),
    ];
    for (final center in bottomRow) {
      expect(center.dy, closeTo(bottomRow.first.dy, 0.6), reason: '末行四个键应在同一行');
    }
    for (var index = 1; index < bottomRow.length; index++) {
      expect(
        bottomRow[index].dx - bottomRow[index - 1].dx,
        closeTo(seven.width + gap, 0.6),
        reason: '末行四键应按单格等距排列',
      );
    }
    for (final size in [zero, colon, subtract, equals]) {
      expect(size.width, closeTo(seven.width, 0.6));
      expect(size.height, closeTo(seven.height, 0.6));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('时间乘除小数标量', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    expect(durationDisplay(tester), '01:30:00');

    await tapKey(tester, 'duration-key-multiply');
    expect(find.byKey(const Key('duration-calc-display')), findsOneWidget);
    expect(find.byKey(const Key('duration-display-hours')), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('duration-key-colon')),
        matching: find.text('.'),
      ),
      findsOneWidget,
    );

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '1.5');
    expect(valueOf(tester, 'duration-calc-expression'), '01:30:00 × 1.5');

    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '02:15:00');
    expect(valueOf(tester, 'duration-calc-expression'), '01:30:00 × 1.5 =');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-4');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:30:00');
  });

  testWidgets('乘除后接加减切回时间输入，结果可继续乘除', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-multiply');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-equals');

    expect(durationDisplay(tester), '02:00:00');
    expect(find.byKey(const Key('duration-display-hours')), findsNothing);

    await tapKey(tester, 'duration-key-multiply');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '04:00:00');
  });

  testWidgets('乘除优先于加减', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-multiply');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-equals');

    expect(durationDisplay(tester), '02:30:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:30:00 + 00:30:00 × 2 =',
    );
  });

  testWidgets('除以零显示错误并可恢复', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-equals');

    expect(find.byKey(const Key('duration-calc-error')), findsOneWidget);
    expect(valueOf(tester, 'duration-calc-error'), '不能除以 0');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-equals');

    expect(find.byKey(const Key('duration-calc-error')), findsNothing);
    expect(durationDisplay(tester), '00:30:00');
  });

  testWidgets('除不尽四舍五入，连续乘除保持精确', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-7');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:08:34');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-7');
    await tapKey(tester, 'duration-key-multiply');
    await tapKey(tester, 'duration-key-7');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '01:00:00');
  });

  testWidgets('乘除后只能输入标量且退回逐字删除', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-multiply');

    expect(find.byKey(const Key('duration-calc-display')), findsOneWidget);
    expect(find.byKey(const Key('duration-display-hours')), findsNothing);
    expect(find.byKey(const Key('duration-key-divide')), findsOneWidget);
    expect(find.byKey(const Key('duration-key-multiply')), findsOneWidget);

    await tapKey(tester, 'duration-key-sign');
    expect(durationDisplay(tester), '0');

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '1.5');

    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '1.');
    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '1');
    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '0');
  });

  testWidgets('时间乘零', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-multiply');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-equals');

    expect(durationDisplay(tester), '00:00:00');
  });

  testWidgets('输入态与结果态卡片高度和按键尺寸保持一致', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    final card = find.byKey(const Key('duration-calc-card'));
    expect(find.byKey(const Key('duration-display-hours')), findsOneWidget);
    expect(find.byKey(const Key('duration-segment-hours')), findsNothing);
    final inputCardSize = tester.getSize(card);
    final inputKeySize = tester.getSize(
      find.byKey(const Key('duration-key-7')),
    );

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-equals');

    expect(durationDisplay(tester), '03:00:00');
    expect(find.byKey(const Key('duration-display-hours')), findsNothing);
    expect(tester.getSize(card).height, closeTo(inputCardSize.height, 0.5));
    final resultKeySize = tester.getSize(
      find.byKey(const Key('duration-key-7')),
    );
    expect(resultKeySize.width, closeTo(inputKeySize.width, 0.5));
    expect(resultKeySize.height, closeTo(inputKeySize.height, 0.5));

    await tapKey(tester, 'duration-key-multiply');
    expect(durationDisplay(tester), '0');
    expect(tester.getSize(card).height, closeTo(inputCardSize.height, 0.5));
    final scalarKeySize = tester.getSize(
      find.byKey(const Key('duration-key-7')),
    );
    expect(scalarKeySize.width, closeTo(inputKeySize.width, 0.5));
    expect(scalarKeySize.height, closeTo(inputKeySize.height, 0.5));
  });

  testWidgets('时间历史记录连续公式为一条并可清空', (tester) async {
    configureSurface(tester);
    final store = MemoryTimeHistoryStore();
    await tester.pumpWidget(harness(TimeCalculationPage(historyStore: store)));

    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-2');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-add');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-equals');

    expect(store.load(), hasLength(1));
    expect(store.load().first.expression, '12:00:00 + 12:01:00 + 13:01:00 =');
    expect(store.load().first.resultText, '37:02:00');

    await tapKey(tester, 'duration-history');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('time-history-entry-0')), findsOneWidget);

    await tester.tap(find.byKey(const Key('time-history-clear')));
    await tester.pumpAndSettle();
    expect(store.load(), isEmpty);

    await tapKey(tester, 'duration-history');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('time-history-empty')), findsOneWidget);
  });

  testWidgets('分段点击修改与冒号输入自动进位', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await tapKey(tester, 'duration-key-9');
    await tapKey(tester, 'duration-key-6');
    expect(durationDisplay(tester), '96:00:00');

    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    await tapKey(tester, 'duration-key-2');
    expect(durationDisplay(tester), '96:52:00');

    await tapKey(tester, 'duration-display-seconds');
    await tapKey(tester, 'duration-key-3');
    await tapKey(tester, 'duration-key-0');
    expect(durationDisplay(tester), '96:52:30');
    expect(displayPart(tester, 'seconds'), '30');

    await tapKey(tester, 'duration-display-hours');
    await tapKey(tester, 'duration-key-1');
    await tapKey(tester, 'duration-key-0');
    await tapKey(tester, 'duration-key-0');
    expect(durationDisplay(tester), '100:52:30');

    await tapKey(tester, 'duration-key-clear');
    await tapKey(tester, 'duration-key-9');
    await tapKey(tester, 'duration-key-6');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-6');
    await tapKey(tester, 'duration-key-4');
    expect(durationDisplay(tester), '97:04:00');
    expect(displayPart(tester, 'hours'), '97');
    expect(displayPart(tester, 'minutes'), '04');
    expect(displayPart(tester, 'seconds'), '00');
  });

  testWidgets('日期推算数量使用内置键盘', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const DateAddPage()));
    await tapKey(tester, 'date-add-amount-field');
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const Key('numeric-sheet-display')), findsOneWidget);
    await tapKey(tester, 'numeric-key-clear');
    await tapKey(tester, 'numeric-key-7');
    await tapKey(tester, 'numeric-key-done');
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('date-add-amount'))).data,
      '7',
    );
    final today = dateOnly(DateTime.now());
    expect(
      valueOf(tester, 'date-add-result-date'),
      formatDate(addDays(today, 7)),
    );
  });

  testWidgets('年龄默认 20 周岁', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const AgePage()));
    expect(valueOf(tester, 'age-years'), '20 岁');
    expect(valueOf(tester, 'age-nominal'), '21 岁');
    expect(find.byKey(const Key('age-days')), findsOneWidget);
    expect(find.byKey(const Key('age-next-birthday')), findsOneWidget);
  });

  testWidgets('上方共值实时预览含正在输入且空挂运算符不归零', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await enterDuration(tester, 0, 30, 0);
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:30:00');

    await tapKey(tester, 'duration-key-add');
    expect(valueOf(tester, 'duration-calc-expression'), '00:30:00 +');
    expect(durationDisplay(tester), '00:00:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:30:00');

    await enterDuration(tester, 0, 15, 0);
    expect(durationDisplay(tester), '00:15:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:45:00');

    await tapKey(tester, 'duration-key-multiply');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '00:30:00 + 00:15:00 ×',
    );
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:45:00');

    await tapKey(tester, 'duration-key-2');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:00:00');

    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '2.5');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:07:30');

    await tapKey(tester, 'duration-key-clear');
    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-divide');
    await tapKey(tester, 'duration-key-0');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 ÷ 0');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 —');
    expect(find.byKey(const Key('duration-calc-error')), findsNothing);

    await tapKey(tester, 'duration-key-2');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:30:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:30:00');
  });

  testWidgets('结果态点击时间块修改并重新等号求值记历史', (tester) async {
    configureSurface(tester);
    final store = MemoryTimeHistoryStore();
    await tester.pumpWidget(harness(TimeCalculationPage(historyStore: store)));

    await enterDuration(tester, 1, 30, 0);
    await tapKey(tester, 'duration-key-add');
    await enterDuration(tester, 0, 45, 0);
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '02:15:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:30:00 + 00:45:00 =',
    );
    expect(store.load(), hasLength(1));

    await tapExpressionChar(tester, 14);
    expect(valueOf(tester, 'duration-calc-expression'), '01:30:00 + 00:45:00');
    expect(durationDisplay(tester), '00:45:00');
    expect(find.byKey(const Key('duration-display-minutes')), findsOneWidget);
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:15:00');
    expect(expressionLeafColor(tester, '00:45:00'), CalcColors.orange);
    expect(store.load(), hasLength(1));

    await tapKey(tester, 'duration-display-minutes');
    await tapDigits(tester, '15');
    expect(durationDisplay(tester), '00:15:00');
    expect(valueOf(tester, 'duration-calc-expression'), '01:30:00 + 00:15:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:45:00');

    await tapExpressionChar(tester, 3);
    expect(durationDisplay(tester), '01:30:00');
    expect(expressionLeafColor(tester, '01:30:00'), CalcColors.orange);
    await tapKey(tester, 'duration-display-hours');
    await tapKey(tester, 'duration-key-2');
    expect(durationDisplay(tester), '02:30:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:45:00');

    await tapKey(tester, 'duration-key-equals');
    expect(find.byKey(const Key('duration-expression-caret')), findsNothing);
    expect(durationDisplay(tester), '02:45:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '02:30:00 + 00:15:00 =',
    );
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:45:00');
    expect(store.load(), hasLength(2));
    expect(store.load().first.expression, '02:30:00 + 00:15:00 =');
    expect(store.load().first.resultText, '02:45:00');
  });

  testWidgets('计算中与结果态点击倍数块切换小数键盘修改', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-add');
    await enterDuration(tester, 0, 30, 0);
    await tapKey(tester, 'duration-key-multiply');
    await tapDigits(tester, '1');
    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '1.5');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:45:00');

    await tapExpressionChar(tester, 23);
    expect(find.byKey(const Key('duration-calc-display')), findsOneWidget);
    expect(find.byKey(const Key('duration-display-hours')), findsNothing);
    expect(durationDisplay(tester), '1.5');
    expect(
      find.descendant(
        of: find.byKey(const Key('duration-key-colon')),
        matching: find.text('.'),
      ),
      findsOneWidget,
    );

    await tapKey(tester, 'duration-key-2');
    expect(durationDisplay(tester), '2');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:30:00 × 2',
    );
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:00:00');

    await tapKey(tester, 'duration-key-colon');
    await tapKey(tester, 'duration-key-5');
    expect(durationDisplay(tester), '2.5');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:15:00');

    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '02:15:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:30:00 × 2.5 =',
    );

    await tapExpressionChar(tester, 23);
    expect(durationDisplay(tester), '2.5');
    await tapKey(tester, 'duration-key-sign');
    expect(durationDisplay(tester), '2.5');
    await tapKey(tester, 'duration-key-backspace');
    expect(durationDisplay(tester), '2.');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 02:00:00');

    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '02:00:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:30:00 × 2 =',
    );
  });

  testWidgets('点击运算符直接替换及跨类别切换重置右操作数', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-add');
    await enterDuration(tester, 0, 30, 0);
    await tapKey(tester, 'duration-key-equals');

    await tapExpressionChar(tester, 9);
    expect(expressionLeafColor(tester, '+'), CalcColors.orange);
    await tapKey(tester, 'duration-key-subtract');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 − 00:30:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:30:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 − 00:30:00 =',
    );

    await tapExpressionChar(tester, 9);
    await tapKey(tester, 'duration-key-multiply');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 × 0');
    expect(durationDisplay(tester), '0');
    expect(
      find.descendant(
        of: find.byKey(const Key('duration-key-colon')),
        matching: find.text('.'),
      ),
      findsOneWidget,
    );
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:00:00');

    await tapKey(tester, 'duration-key-3');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 03:00:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '03:00:00');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 × 3 =');
  });

  testWidgets('间隙光标插入新项与成对删除保持算式合法', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-add');
    await enterDuration(tester, 2, 0, 0);
    await tapKey(tester, 'duration-key-equals');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 02:00:00 =',
    );

    await tapExpressionCaretAt(tester, 8);
    expect(find.text('插入'), findsOneWidget);
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    expect(durationDisplay(tester), '00:00:00');

    await tapKey(tester, 'duration-key-colon');
    await tapDigits(tester, '15');
    expect(durationDisplay(tester), '00:15:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:15:00 + 02:00:00',
    );
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 03:15:00');

    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '03:15:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:15:00 + 02:00:00 =',
    );

    await tapKey(tester, 'duration-key-backspace');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 + 00:15:00');
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:15:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '01:15:00');

    await tapExpressionCaretAt(tester, 9);
    expect(expressionLeafColor(tester, '+'), CalcColors.orange);
    await tapKey(tester, 'duration-key-backspace');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:00:00');

    await tapKey(tester, 'duration-key-add');
    expect(find.byKey(const Key('duration-expression-caret')), findsNothing);
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 +');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:00:00');

    await tapKey(tester, 'duration-key-colon');
    await tapDigits(tester, '30');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 01:30:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '01:30:00');
    expect(
      valueOf(tester, 'duration-calc-expression'),
      '01:00:00 + 00:30:00 =',
    );
  });

  testWidgets('报错态点击算式直接恢复修改且编辑态除零可就地修复', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-divide');
    await tapDigits(tester, '0');
    await tapKey(tester, 'duration-key-equals');
    expect(valueOf(tester, 'duration-calc-error'), '不能除以 0');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 ÷ 0 =');

    await tapExpressionCaretAt(tester, 11);
    expect(find.byKey(const Key('duration-calc-error')), findsNothing);
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 ÷ 0');
    expect(durationDisplay(tester), '0');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 —');
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    await tapKey(tester, 'duration-key-sign');
    expect(durationDisplay(tester), '0');

    await tapKey(tester, 'duration-key-4');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:15:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:15:00');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 ÷ 4 =');

    await tapKey(tester, 'duration-key-clear');
    await enterDuration(tester, 1, 0, 0);
    await tapKey(tester, 'duration-key-divide');
    await tapDigits(tester, '0');
    await tapExpressionCaretAt(tester, 11);
    await tapKey(tester, 'duration-key-equals');
    expect(find.byKey(const Key('duration-calc-error')), findsNothing);
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    expect(durationDisplay(tester), '0');

    await tapKey(tester, 'duration-key-5');
    expect(valueOf(tester, 'duration-calc-total-seconds'), '共 00:12:00');
    await tapKey(tester, 'duration-key-equals');
    expect(durationDisplay(tester), '00:12:00');
    expect(valueOf(tester, 'duration-calc-expression'), '01:00:00 ÷ 5 =');
  });

  testWidgets('长算式横向滑动跟随光标且编辑态卡片与按键尺寸不变', (tester) async {
    configureSurface(tester);
    await tester.pumpWidget(harness(const TimeCalculationPage()));

    final card = find.byKey(const Key('duration-calc-card'));
    final cardHeight = tester.getSize(card).height;
    final keySize = tester.getSize(find.byKey(const Key('duration-key-7')));

    for (var hour = 5; hour <= 9; hour++) {
      await enterDuration(tester, hour, 0, 0);
      await tapKey(tester, 'duration-key-add');
    }
    await enterDuration(tester, 10, 0, 0);
    await tester.pump();

    final scrollable = find
        .ancestor(
          of: find.byKey(const Key('duration-calc-expression')),
          matching: find.byType(Scrollable),
        )
        .first;
    final scrollPosition = tester.state<ScrollableState>(scrollable).position;
    expect(scrollPosition.maxScrollExtent, greaterThan(0));
    expect(scrollPosition.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);

    await tapExpressionChar(tester, 2);
    expect(find.byKey(const Key('duration-expression-caret')), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    final cardRect = tester.getRect(card);
    final caretRect = tester.getRect(
      find.byKey(const Key('duration-expression-caret')),
    );
    expect(caretRect.left, greaterThanOrEqualTo(cardRect.left));
    expect(caretRect.right, lessThanOrEqualTo(cardRect.right));
    expect(tester.getSize(card).height, closeTo(cardHeight, 0.5));
    expect(
      tester.getSize(find.byKey(const Key('duration-key-7'))).height,
      closeTo(keySize.height, 0.5),
    );
    expect(
      tester.getSize(find.byKey(const Key('duration-key-7'))).width,
      closeTo(keySize.width, 0.5),
    );

    await tapKey(tester, 'duration-key-equals');
    expect(find.byKey(const Key('duration-expression-caret')), findsNothing);
    expect(tester.getSize(card).height, closeTo(cardHeight, 0.5));
    expect(tester.takeException(), isNull);
  });
}
