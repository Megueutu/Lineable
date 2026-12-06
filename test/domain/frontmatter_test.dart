import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/domain/frontmatter.dart';

void main() {
  const note = '''
---
title: Ano Novo Chinês
# comentário do usuário
tags: [cultura, viagem]
date: 2026-02-17
links:
  - festival-das-lanternas
  - {to: pequim, dir: out, label: inspirou}
status: lendo
---
Texto com [[festival-das-lanternas|Festival]].
''';

  group('parse', () {
    test('splits data and body', () {
      final doc = Frontmatter.parse(note);
      expect(doc.data['title'], 'Ano Novo Chinês');
      expect(doc.data['tags'], ['cultura', 'viagem']);
      expect(doc.data['status'], 'lendo');
      expect((doc.data['links']! as List)[1], {
        'to': 'pequim',
        'dir': 'out',
        'label': 'inspirou',
      });
      expect(doc.body, 'Texto com [[festival-das-lanternas|Festival]].\n');
    });

    test('document without frontmatter keeps whole body', () {
      final doc = Frontmatter.parse('# Só texto\n');
      expect(doc.data, isEmpty);
      expect(doc.body, '# Só texto\n');
      expect(doc.rawYaml, isNull);
    });

    test('unterminated fence is treated as body', () {
      final doc = Frontmatter.parse('---\ntitle: x\nsem fechamento');
      expect(doc.data, isEmpty);
    });

    test('handles CRLF and BOM', () {
      final doc = Frontmatter.parse('﻿---\r\ntitle: Win\r\n---\r\ncorpo');
      expect(doc.data['title'], 'Win');
      expect(doc.body, 'corpo');
    });

    test('rejects non-mapping frontmatter', () {
      expect(
        () => Frontmatter.parse('---\n- a\n- b\n---\n'),
        throwsA(isA<FrontmatterException>()),
      );
    });
  });

  group('update', () {
    test('changes a key and preserves comments, order and body', () {
      final out = Frontmatter.update(note, set: {'status': 'lido'});
      expect(out, contains('# comentário do usuário'));
      expect(out, contains('status: lido'));
      expect(out.indexOf('title:'), lessThan(out.indexOf('tags:')));
      expect(Frontmatter.parse(out).body, Frontmatter.parse(note).body);
    });

    test('adds and removes keys', () {
      final out = Frontmatter.update(
        note,
        set: {'icon': 'lantern'},
        remove: {'status'},
      );
      final data = Frontmatter.parse(out).data;
      expect(data['icon'], 'lantern');
      expect(data.containsKey('status'), isFalse);
    });

    test('creates frontmatter when missing', () {
      final out = Frontmatter.update('corpo\n', set: {'title': 'Nova'});
      final doc = Frontmatter.parse(out);
      expect(doc.data['title'], 'Nova');
      expect(doc.body, 'corpo\n');
    });
  });

  test('compose round-trips', () {
    final text = Frontmatter.compose({
      'title': 'Nova nota',
      'tags': ['a', 'b'],
      'date': DateTime(2026, 2, 17),
    }, 'Corpo\n');
    final doc = Frontmatter.parse(text);
    expect(doc.data['title'], 'Nova nota');
    expect(doc.data['tags'], ['a', 'b']);
    expect(doc.data['date'], '2026-02-17');
    expect(doc.body, 'Corpo\n');
  });
}
