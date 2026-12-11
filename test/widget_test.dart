import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurallearn/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows the NeuralLearn workspace', (tester) async {
    await tester.pumpWidget(const NeuralLearnApp());
    await tester.pumpAndSettle();
    expect(find.text('NeuralLearn'), findsOneWidget);
    expect(find.text('YOUR KNOWLEDGE WORKSPACE'), findsOneWidget);
    expect(find.text('Make connections.\\nUnderstand more.'), findsOneWidget);
  });
}
