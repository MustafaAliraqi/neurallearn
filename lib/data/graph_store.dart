import 'package:shared_preferences/shared_preferences.dart';

import '../domain/knowledge_graph.dart';

/// Small local persistence adapter. The domain graph remains storage-agnostic.
class GraphStore {
  static const storageKey = 'neurallearn.graph.v1';

  Future<KnowledgeGraph> load() async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(storageKey);
    if (json == null || json.isEmpty) return KnowledgeGraph();
    try {
      return KnowledgeGraph.importJson(json);
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Saved knowledge graph is invalid: $error');
    }
  }

  Future<void> save(KnowledgeGraph graph) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(storageKey, graph.exportJson());
    if (!saved) throw StateError('Could not persist the knowledge graph.');
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(storageKey);
  }
}
