import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dapur_kos/main.dart';

void main() {
  testWidgets('DapurKos login, katalog, favorit, profil, dan detail flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const DapurKosApp());

    expect(find.text('DapurKos'), findsOneWidget);
    expect(find.text('Masak Hemat & Praktis Anak Kos'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'budi@kos.id',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'rahasia123',
    );
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Mau masak apa hari ini?'), findsOneWidget);
    expect(find.text('Nasi Goreng Telur Kornet'), findsOneWidget);
    expect(find.text('Tumis Kangkung Bawang Putih'), findsOneWidget);
    expect(find.text('Orak-Arik Telur Sosis'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNWidgets(5));

    await tester.tap(find.text('Sayur'));
    await tester.pumpAndSettle();
    expect(find.text('Tumis Kangkung Bawang Putih'), findsOneWidget);
    expect(find.text('Nasi Goreng Telur Kornet'), findsNothing);

    await tester.tap(find.text('Semua'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nasi Goreng Telur Kornet'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Resep'), findsOneWidget);
    expect(find.text('Bahan-bahan'), findsOneWidget);
    expect(find.text('Langkah Memasak'), findsOneWidget);
    expect(find.text('Catatan Modifikasi Anak Kos'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorit'));
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Resep Favorit'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('budi@kos.id'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });
}
