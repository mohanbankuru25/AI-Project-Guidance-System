import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/main.dart';

void main() {
  testWidgets('Application starts successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AcademicMentorApp());

    expect(find.text('ProjectMentor AI'), findsWidgets);
  });
}