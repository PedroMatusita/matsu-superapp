import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:super_app/main.dart';

void main() {
  testWidgets('home opens notes and its editor', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NoteApp());
    await tester.pumpAndSettle();

    expect(find.text('Gestão de gastos'), findsOneWidget);
    expect(find.text('Exportar dados'), findsOneWidget);
    await tester.tap(find.text('Notas'));
    await tester.pumpAndSettle();

    expect(find.text('Notas'), findsOneWidget);
    expect(find.text('Nenhuma nota encontrada.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Título'), findsOneWidget);
    expect(find.text('Pronto'), findsOneWidget);
  });

  testWidgets('adds and toggles a checklist item inside a note', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NoteApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Notas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Adicionar checklist'));
    await tester.pumpAndSettle();

    expect(find.byType(Checkbox), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    final checkbox = tester.widget<Checkbox>(find.byType(Checkbox));
    expect(checkbox.value, isTrue);
  });

  testWidgets('opens the spending module and displays its monthly report', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NoteApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gestão de gastos'));
    await tester.pumpAndSettle();

    expect(find.text('Lançamentos do mês'), findsOneWidget);
    expect(find.text('Entradas'), findsOneWidget);
    expect(find.text('Despesas'), findsOneWidget);
    expect(find.text('Saldo'), findsOneWidget);
  });

  testWidgets('creates an expense under a new category', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NoteApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gestão de gastos'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Categorias de despesas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Mercado');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lançamento'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '12,50');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercado').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Despesa · Mercado'), findsOneWidget);
    expect(find.text('Despesas por categoria'), findsOneWidget);
  });
}
