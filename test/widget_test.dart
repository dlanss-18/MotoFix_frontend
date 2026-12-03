import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motofix/utils/app_colors.dart';
import 'package:motofix/widgets/empty_state.dart';
import 'package:motofix/widgets/status_badge.dart';

void main() {
  testWidgets('EmptyState menampilkan judul dan pesan', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            title: 'Belum ada pelanggan',
            message: 'Tambahkan pelanggan pertama.',
          ),
        ),
      ),
    );

    expect(find.text('Belum ada pelanggan'), findsOneWidget);
    expect(find.text('Tambahkan pelanggan pertama.'), findsOneWidget);
  });

  testWidgets('StatusBadge menampilkan label status', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusBadge(status: 'dikerjakan')),
      ),
    );

    expect(find.text('Dikerjakan'), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byType(Icon)).color,
      AppColors.blue,
    );
  });
}
