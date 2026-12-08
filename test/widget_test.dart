import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:post_reader/ask_ai_screen.dart';
import 'package:post_reader/main.dart';
import 'package:post_reader/post.dart';

const _post = {
  'userId': 1,
  'id': 1,
  'title': 'First post',
  'body': 'Post body',
};
const _screen = MaterialApp(home: PostListScreen());

void main() {
  test('Post has a nullable id and omits it when sending JSON', () {
    final post = Post.fromJson(_post);
    expect(post.id, 1);
    expect(post.toJson(), {
      'userId': 1,
      'title': 'First post',
      'body': 'Post body',
    });
    expect(Post.fromJson(post.toJson()).id, isNull);
  });

  testWidgets('GET shows loading and then data without refetching on rebuild', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var requests = 0;
    final client = MockClient((request) {
      requests++;
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'https://jsonplaceholder.typicode.com/posts',
      );
      return response.future;
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(_screen);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      response.complete(http.Response(jsonEncode([_post]), 200));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('First post'), findsOneWidget);
      expect(find.text('Post body'), findsOneWidget);
      expect(requests, 1);
    }, () => client);
  });

  testWidgets('GET times out after ten seconds and offers Retry', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    final client = MockClient((_) => response.future);
    await http.runWithClient(() async {
      await tester.pumpWidget(_screen);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.textContaining('TimeoutException'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      response.complete(http.Response('[]', 200));
      await tester.pump();
    }, () => client);
  });

  testWidgets('Retry and pull-to-refresh issue new GETs and handle errors', (
    tester,
  ) async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      if (requests == 1) return http.Response('{}', 404);
      if (requests == 3) return http.Response('{}', 503);
      final title = requests == 2 ? 'First post' : 'Refreshed post';
      return http.Response(
        jsonEncode([
          {..._post, 'title': title},
        ]),
        200,
      );
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(_screen);
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed to load posts (404)'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('First post'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('Failed to load posts (503)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Refreshed post'), findsOneWidget);
      expect(requests, 4);
    }, () => client);
  });

  testWidgets(
    'POST sends the sample JSON and displays the returned id or error',
    (tester) async {
      var sends = 0;
      final client = MockClient((request) async {
        if (request.method == 'GET') return http.Response('[]', 200);
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          'https://jsonplaceholder.typicode.com/posts',
        );
        expect(
          request.headers['content-type'],
          'application/json; charset=UTF-8',
        );
        final sent = jsonDecode(request.body) as Map<String, dynamic>;
        expect(sent, {
          'userId': 1,
          'title': 'Hello from Flutter',
          'body': 'My first POST',
        });
        if (++sends == 2) return http.Response('{}', 500);
        return http.Response(jsonEncode({...sent, 'id': 101}), 201);
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(_screen);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Send sample post'));
        await tester.pumpAndSettle();
        expect(find.text('Created post #101'), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Send sample post'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Failed to create post (500)'),
          findsOneWidget,
        );
      }, () => client);
    },
  );

  testWidgets('Ask AI sends the prompt and shows waiting, answer and error', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var sends = 0;
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/chat');
      expect(request.headers, isNot(contains('authorization')));
      final sent = jsonDecode(request.body) as Map<String, dynamic>;
      expect((sent['messages'] as List<dynamic>).last, {
        'role': 'user',
        'content': 'What is GET?',
      });
      expect(sent['stream'], false);
      if (++sends == 2) return http.Response('{}', 503);
      return response.future;
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const MaterialApp(home: AskAiScreen()));
      await tester.enterText(find.byType(TextField), 'What is GET?');
      await tester.tap(find.text('Send'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      response.complete(
        http.Response(
          jsonEncode({
            'message': {'content': 'GET retrieves data.'},
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('GET retrieves data.'), findsOneWidget);

      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Failed to get an AI answer (503)'),
        findsOneWidget,
      );
    }, () => client);
  });
}
