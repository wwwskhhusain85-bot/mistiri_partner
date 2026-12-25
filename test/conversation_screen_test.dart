import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mistiri_partner/screens/chat/conversation_screen.dart';

void main() {
  testWidgets('composer enables send only when text is entered',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ConversationScreen(
          customerName: 'Customer',
          orderId: 'ORDER-1',
        ),
      ),
    );

    expect(find.byIcon(Icons.mic), findsOneWidget);
    expect(find.text('ORDER-1'), findsNothing);
    expect(find.byTooltip('Call customer'), findsOneWidget);
    var sendButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.send),
        matching: find.byType(IconButton),
      ),
    );
    expect(sendButton.onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pump();

    expect(find.byIcon(Icons.send), findsOneWidget);
    sendButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.send),
        matching: find.byType(IconButton),
      ),
    );
    expect(sendButton.onPressed, isNotNull);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.byIcon(Icons.send), findsOneWidget);
    sendButton = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.send),
        matching: find.byType(IconButton),
      ),
    );
    expect(sendButton.onPressed, isNull);
  });
}
