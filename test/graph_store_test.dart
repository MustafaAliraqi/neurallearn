import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:neurallearn/data/graph_store.dart';
import 'package:neurallearn/domain/knowledge_graph.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('persists nodes and evidence relationships across reloads', () async {
    final store = GraphStore();
    final now = DateTime.utc(2026, 12, 11);
    final graph = KnowledgeGraph();
    graph.addNode(GraphNode(id: 'claim-1', type: GraphNodeType.claim, label: 'Claim', createdAt: now, updatedAt: now));
    graph.addNode(GraphNode(id: 'evidence-1', type: GraphNodeType.evidence, label: 'Evidence', createdAt: now, updatedAt: now));
    graph.addEdge(GraphEdge(id: 'supports-1', from: 'evidence-1', to: 'claim-1', relation: GraphRelationType.supports, createdAt: now));
    await store.save(graph);

    final restored = await store.load();
    expect(restored.nodeCount, 2);
    expect(restored.edgeCount, 1);
    expect(restored.edges.single.relation, GraphRelationType.supports);
    expect(restored.node('claim-1')?.label, 'Claim');
  });

  test('returns an empty graph when there is no saved graph', () async {
    final graph = await GraphStore().load();
    expect(graph.nodeCount, 0);
    expect(graph.edgeCount, 0);
  });
}
