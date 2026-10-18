import 'dart:math' as math;

import 'package:endless_mahjong/app/app.dart';
import 'package:endless_mahjong/app/screens/settings_screen.dart';
import 'package:endless_mahjong/app/screens/sheets.dart';
import 'package:endless_mahjong/app/state/save_data.dart';
import 'package:endless_mahjong/app/theme/design.dart';
import 'package:endless_mahjong/core/remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression for 18 Oct: the theme replaced its text styles and lost their colour, so card text rendered
/// white on white. These tests use the real app theme.
double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Future<AppServices> pumpReal(WidgetTester t) async {
  t.view.physicalSize = const Size(402, 874) * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = AppServices.create(data: SaveData.fresh()..tutorialDone = true, store: MemorySaveStore(), config: RemoteConfig.defaults());
  await t.pumpWidget(MahjongApp(services: s));
  await t.pump();
  return s;
}

/// The nearest opaque fill behind [e] (a Material or a decorated box), else [fallback].
Color backgroundOf(Element e, Color fallback) {
  Color? found;
  e.visitAncestorElements((a) {
    final w = a.widget;
    Color? c;
    if (w is Material && w.type != MaterialType.transparency) c = w.color;
    if (w is DecoratedBox && w.decoration is BoxDecoration) c = (w.decoration as BoxDecoration).color;
    if (w is Container && w.decoration is BoxDecoration) c = (w.decoration as BoxDecoration).color;
    if (c != null && c.a > 0.9) {
      found = c;
      return false;
    }
    return true;
  });
  return found ?? fallback;
}

void expectReadable(WidgetTester t, Finder scope, Color background, String where) {
  final paragraphs = find.descendant(of: scope, matching: find.byType(RichText));
  expect(paragraphs, findsWidgets, reason: where);
  for (final e in paragraphs.evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    final color = p.text.style?.color;
    final text = p.text.toPlainText();
    if (text.trim().isEmpty) continue;
    expect(color, isNotNull, reason: '$where: "$text" has no colour');
    final bg = backgroundOf(e, background);
    expect(contrast(color!, bg), greaterThanOrEqualTo(4.5), reason: '$where: "$text" contrast ${contrast(color, bg).toStringAsFixed(2)}');
  }
}

void main() {
  testWidgets('home_card_text_is_dark_on_light_cards', (t) async {
    await pumpReal(t);
    for (final card in find.byType(AppCard).evaluate()) {
      expectReadable(t, find.byWidget(card.widget), const Color(0xFFFFFFFF), 'home card');
    }
  });

  testWidgets('settings_text_is_readable', (t) async {
    await pumpReal(t);
    Navigator.of(t.element(find.byType(Scaffold).first)).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    await t.pumpAndSettle();
    for (final card in find.byType(AppCard).evaluate()) {
      expectReadable(t, find.byWidget(card.widget), const Color(0xFFFFFFFF), 'settings card');
    }
  });

  testWidgets('stuck_sheet_text_is_readable', (t) async {
    await pumpReal(t);
    final ctx = t.element(find.byType(Scaffold).first);
    showStuckSheet(ctx, shufflePossible: true, continueAvailable: true);
    await t.pumpAndSettle();
    final title = find.text('No pairs are open.');
    final p = t.renderObject<RenderParagraph>(find.descendant(of: title, matching: find.byType(RichText)));
    expect(contrast(p.text.style!.color!, const Color(0xFFFDFBF7)), greaterThanOrEqualTo(4.5));
  });
}
