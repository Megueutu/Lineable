import 'package:flutter_test/flutter_test.dart';
import 'package:lineable/domain/codecs.dart';
import 'package:lineable/domain/frontmatter.dart';
import 'package:lineable/domain/models.dart';

void main() {
  group('NoteCodec', () {
    test('decodes reserved keys and keeps free properties', () {
      final doc = Frontmatter.parse('''
---
title: Ano Novo Chinês
icon: lantern
shape: hexagon
tags: [cultura, viagem]
date: 2026-02-17
links:
  - festival
  - {to: pequim, dir: out, label: inspirou}
status: lendo
nota: 8
---
corpo
''');
      final meta = NoteCodec.decode('viagem/ano-novo-chines.md', doc);
      expect(meta.id, 'ano-novo-chines');
      expect(meta.folder, 'viagem');
      expect(meta.title, 'Ano Novo Chinês');
      expect(meta.shape, NodeShape.hexagon);
      expect(meta.tags, ['cultura', 'viagem']);
      expect(meta.date, '2026-02-17');
      expect(meta.links, [
        const LinkRef(to: 'festival'),
        const LinkRef(to: 'pequim', dir: LinkDirection.out, label: 'inspirou'),
      ]);
      expect(meta.properties, {'status': 'lendo', 'nota': 8});
    });

    test('falls back to id when title is missing', () {
      final meta = NoteCodec.decode(
        'x.md',
        Frontmatter.parse('sem frontmatter'),
      );
      expect(meta.title, 'x');
    });

    test('encodes links compactly', () {
      expect(
        NoteCodec.encodeLinks(const [
          LinkRef(to: 'a'),
          LinkRef(to: 'b', dir: LinkDirection.into),
        ]),
        [
          'a',
          {'to': 'b', 'dir': 'in'},
        ],
      );
    });
  });

  test('FolderCodec decodes type, shapes and theme', () {
    final doc = Frontmatter.parse('''
---
type: subspace
title: Faculdade
layout: radial
shapes: {note: diamond, static: star, bogus: circle}
theme:
  accent: "#7C5CFF"
  font: {heading: Literata, body: Inter}
  linePalette: ["#E53935"]
---
Descrição
''');
    final meta = FolderCodec.decode('estudos/faculdade', doc);
    expect(meta.type, FolderType.subspace);
    expect(meta.layout, GraphLayout.radial);
    expect(meta.shapes, {
      NodeKind.note: NodeShape.diamond,
      NodeKind.static: NodeShape.star,
    });
    expect(meta.theme.accent, '#7C5CFF');
    expect(meta.theme.headingFont, 'Literata');
    expect(meta.theme.linePalette, ['#E53935']);
    expect(meta.description, 'Descrição');
  });

  test('SpaceTheme inherits missing values', () {
    const parent = SpaceTheme(
      accent: '#111111',
      bodyFont: 'Inter',
      linePalette: ['#1'],
    );
    const child = SpaceTheme(accent: '#222222');
    final merged = child.inheritFrom(parent);
    expect(merged.accent, '#222222');
    expect(merged.bodyFont, 'Inter');
    expect(merged.linePalette, ['#1']);
  });

  test('LineCodec decodes manual and auto lines', () {
    final manual = LineCodec.decode(
      'v/viagem.line.md',
      Frontmatter.parse(
        '---\ntitle: Viagem\ncolor: "#E5484D"\nnodes: [a, b]\n---\n',
      ),
    );
    expect(manual.id, 'viagem');
    expect(manual.mode, LineMode.manual);
    expect(manual.nodes, ['a', 'b']);

    final auto = LineCodec.decode(
      'v/fac.line.md',
      Frontmatter.parse(
        '---\ntitle: Fac\nmode: auto\nfilter: {tag: faculdade}\nsort: date\n---\n',
      ),
    );
    expect(auto.mode, LineMode.auto);
    expect(auto.filter, {'tag': 'faculdade'});
    expect(auto.sort, 'date');
  });

  group('WikiLinks', () {
    test('extracts targets, aliases and ignores headings', () {
      final links = WikiLinks.extract('Veja [[a]], [[b|Bê]] e [[c#seção|Cê]].');
      expect(links, const [
        WikiLink(target: 'a'),
        WikiLink(target: 'b', alias: 'Bê'),
        WikiLink(target: 'c', alias: 'Cê'),
      ]);
    });

    test('renames only matching targets', () {
      expect(
        WikiLinks.rename('[[a|A]] [[ab]] [[a#x]]', 'a', 'z'),
        '[[z|A]] [[ab]] [[z#x]]',
      );
    });
  });

  test('kindOfPath', () {
    expect(kindOfPath('s/_meta.md'), VaultFileKind.folderMeta);
    expect(kindOfPath('s/v.line.md'), VaultFileKind.line);
    expect(kindOfPath('s/n.md'), VaultFileKind.note);
    expect(kindOfPath('_assets/x.png'), VaultFileKind.other);
  });

  test('resolveShape follows note → space → app', () {
    expect(
      resolveShape(kind: NodeKind.note, own: NodeShape.star),
      NodeShape.star,
    );
    expect(
      resolveShape(
        kind: NodeKind.note,
        spaceDefaults: {NodeKind.note: NodeShape.diamond},
      ),
      NodeShape.diamond,
    );
    expect(resolveShape(kind: NodeKind.subspace), NodeShape.hexagon);
    expect(resolveShape(kind: NodeKind.static), NodeShape.roundedSquare);
  });
}
