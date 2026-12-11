import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurallearn/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows the NeuralLearn workspace', (tester) async {
    await tester.pumpWidget(const NeuralLearnApp());
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('NeuralLearn'), findsOneWidget);
    expect(find.text('Knowledge library'), findsOneWidget);
    expect(find.text('Start building your knowledge graph'), findsOneWidget);
  });
}
