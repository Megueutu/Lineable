import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/domain/slug.dart';

void main() {
  group('slugify', () {
    test('strips diacritics and spaces', () {
      expect(slugify('Ano Novo Chinês'), 'ano-novo-chines');
      expect(slugify('Ação & Reação: 2ª parte'), 'acao-reacao-2-parte');
    });

    test('collapses separators and trims dashes', () {
      expect(slugify('  --Grafos -- aula 3!!  '), 'grafos-aula-3');
    });

    test('never returns empty', () {
      expect(slugify('🧧'), 'nota');
      expect(slugify(''), 'nota');
    });

    test('limits length without trailing dash', () {
      final slug = slugify('palavra ' * 30);
      expect(slug.length, lessThanOrEqualTo(80));
      expect(slug.endsWith('-'), isFalse);
    });
  });

  group('uniqueId', () {
    test('returns base when free', () {
      expect(uniqueId('nota', (_) => false), 'nota');
    });

    test('appends the first free suffix', () {
      final taken = {'nota', 'nota-2'};
      expect(uniqueId('nota', taken.contains), 'nota-3');
    });
  });

  test('isValidId', () {
    expect(isValidId('ano-novo-chines'), isTrue);
    expect(isValidId('Ano'), isFalse);
    expect(isValidId('a--b'), isFalse);
    expect(isValidId('-a'), isFalse);
  });
}
