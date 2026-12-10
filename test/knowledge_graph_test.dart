import 'package:flutter_test/flutter_test.dart';
import 'package:neurallearn/domain/knowledge_graph.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1);

  GraphNode makeNode(String id, String label) => GraphNode(
    id: id,
    type: GraphNodeType.concept,
    label: label,
    createdAt: now,
    updatedAt: now,
  );

  GraphEdge makeEdge(String id, String from, String to) => GraphEdge(
    id: id,
    from: from,
    to: to,
    relation: GraphRelationType.relatesTo,
    createdAt: now,
  );

  test('adds nodes and connects them with typed relationships', () {
    final graph = KnowledgeGraph();
    graph.addNode(makeNode('a', 'Neural networks'));
    graph.addNode(makeNode('b', 'Representation learning'));
    graph.addEdge(makeEdge('ab', 'a', 'b'));

    expect(graph.nodeCount, 2);
    expect(graph.edgeCount, 1);
    expect(graph.neighbors('a').single.id, 'b');
  });

  test('rejects dangling edges and duplicate identifiers', () {
    final graph = KnowledgeGraph();
    graph.addNode(makeNode('a', 'A'));
    expect(() => graph.addNode(makeNode('a', 'Again')), throwsStateError);
    expect(() => graph.addEdge(makeEdge('bad', 'a', 'missing')), throwsStateError);
  });

  test('removing a node also removes its incident relationships', () {
    final graph = KnowledgeGraph();
    graph.addNode(makeNode('a', 'A'));
    graph.addNode(makeNode('b', 'B'));
    graph.addEdge(makeEdge('ab', 'a', 'b'));
    graph.removeNode('a');

    expect(graph.nodeCount, 1);
    expect(graph.edgeCount, 0);
  });

  test('search filters by text and node type', () {
    final graph = KnowledgeGraph();
    graph.addNode(makeNode('a', 'Neural networks'));
    graph.addNode(GraphNode(
      id: 'doc',
      type: GraphNodeType.document,
      label: 'Neural networks paper',
      createdAt: now,
      updatedAt: now,
    ));

    expect(graph.search('neural').length, 2);
    expect(graph.search('neural', type: GraphNodeType.document).single.id, 'doc');
  });

  test('exports and imports a portable graph without losing links', () {
    final graph = KnowledgeGraph();
    graph.addNode(makeNode('a', 'A'));
    graph.addNode(makeNode('b', 'B'));
    graph.addEdge(makeEdge('ab', 'a', 'b'));

    final restored = KnowledgeGraph.importJson(graph.exportJson());
    expect(restored.nodeCount, 2);
    expect(restored.edgeCount, 1);
    expect(restored.edge('ab')?.to, 'b');
  });

  test('rejects unsupported schema versions', () {
    expect(
      () => KnowledgeGraph.fromJson({'schemaVersion': 99}),
      throwsFormatException,
    );
  });
}
