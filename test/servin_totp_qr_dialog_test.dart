import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service_manager_front/src/modules/servin/view/dialogs/totp_qr_dialog.dart';
import 'package:service_manager_front/src/modules/servin/view/widgets/qr_matrix_view.dart';

void main() {
  testWidgets('TotpQrDialog renders the QR, issuer label and share action', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TotpQrDialog(
            issuer: 'Neptuno',
            nickname: 'mi-establecimiento',
            secret: 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrMatrixView), findsOneWidget);
    expect(find.text('Neptuno · mi-establecimiento'), findsOneWidget);
    expect(find.text('Compartir imagen'), findsOneWidget);
  });

  testWidgets('TotpQrDialog shows an error for an invalid secret', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TotpQrDialog(
            issuer: 'Neptuno',
            nickname: 'demo',
            secret: 'NO-ES-BASE32',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QrMatrixView), findsNothing);
    expect(find.textContaining('no es Base32 válido'), findsOneWidget);
  });
}
