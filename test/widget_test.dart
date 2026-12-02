import 'package:flutter_test/flutter_test.dart';
import 'package:stockflow/main.dart';

void main() {
  testWidgets('La fachada arranca y muestra el panel', (tester) async {
    await tester.pumpWidget(const StockFlowApp());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('StockFlow'), findsWidgets);
  });
}
