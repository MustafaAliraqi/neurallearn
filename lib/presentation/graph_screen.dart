import 'dart:math' as math;

// Flutter 3.50 is migrating Material APIs; keep the stable API until its replacement is available.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/graph_store.dart';
import '../domain/knowledge_graph.dart';

class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  final _store = GraphStore();
  final _search = TextEditingController();
  KnowledgeGraph _graph = KnowledgeGraph();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  Future<void> _load() async {
    try {
      final graph = await _store.load();
      if (!mounted) return;
      setState(() { _graph = graph; _loading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = error.toString(); _loading = false; });
    }
  }

  Future<void> _persist() async {
    try {
      await _store.save(_graph);
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _addNode() async {
    final label = TextEditingController();
    final description = TextEditingController();
    final sourceUri = TextEditingController();
    final documentHash = TextEditingController();
    final anchor = TextEditingController();
    GraphNodeType type = GraphNodeType.concept;
    final result = await showDialog<GraphNode>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Add graph node'),
        content: SizedBox(width: 420, child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
          const SizedBox(height: 12),
          DropdownButtonFormField<GraphNodeType>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'Node type'),
            items: GraphNodeType.values.map((value) => DropdownMenuItem(value: value, child: Text(_nodeTypeName(value)))).toList(),
            onChanged: (value) => refresh(() => type = value ?? GraphNodeType.concept),
          ),
          const SizedBox(height: 12),
          TextField(controller: description, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Description / source context')),
          const SizedBox(height: 10),
          TextField(controller: sourceUri, decoration: const InputDecoration(labelText: 'Source URI (optional)')),
          const SizedBox(height: 10),
          TextField(controller: documentHash, decoration: const InputDecoration(labelText: 'Document SHA-256 (optional)')),
          const SizedBox(height: 10),
          TextField(controller: anchor, decoration: const InputDecoration(labelText: 'Passage anchor (optional)')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final name = label.text.trim();
            if (name.isEmpty) return;
            final now = DateTime.now().toUtc();
            Navigator.pop(context, GraphNode(id: now.microsecondsSinceEpoch.toString(), type: type, label: name, description: description.text.trim(), sourceUri: sourceUri.text.trim().isEmpty ? null : sourceUri.text.trim(), documentHash: documentHash.text.trim().isEmpty ? null : documentHash.text.trim(), anchor: anchor.text.trim().isEmpty ? null : anchor.text.trim(), createdAt: now, updatedAt: now));
          }, child: const Text('Add node')),
        ],
      )),
    );
    label.dispose(); description.dispose(); sourceUri.dispose(); documentHash.dispose(); anchor.dispose();
    if (result == null) return;
    setState(() => _graph.addNode(result));
    await _persist();
  }

  Future<void> _connectNodes() async {
    if (_graph.nodes.length < 2) {
      _message('Add at least two nodes before creating a relationship.');
      return;
    }
    String from = _graph.nodes.first.id;
    String to = _graph.nodes[1].id;
    GraphRelationType relation = GraphRelationType.relatesTo;
    final note = TextEditingController();
    final created = await showDialog<GraphEdge>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Connect evidence and ideas'),
        content: SizedBox(width: 440, child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(initialValue: from, decoration: const InputDecoration(labelText: 'From'), items: _graph.nodes.map((node) => DropdownMenuItem(value: node.id, child: Text(node.label, overflow: TextOverflow.ellipsis))).toList(), onChanged: (value) => refresh(() => from = value ?? from)),
          const SizedBox(height: 10),
          DropdownButtonFormField<GraphRelationType>(initialValue: relation, decoration: const InputDecoration(labelText: 'Relationship'), items: GraphRelationType.values.map((value) => DropdownMenuItem(value: value, child: Text(_relationName(value)))).toList(), onChanged: (value) => refresh(() => relation = value ?? relation)),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(initialValue: to, decoration: const InputDecoration(labelText: 'To'), items: _graph.nodes.map((node) => DropdownMenuItem(value: node.id, child: Text(node.label, overflow: TextOverflow.ellipsis))).toList(), onChanged: (value) => refresh(() => to = value ?? to)),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: const InputDecoration(labelText: 'Why are these connected? (optional)')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            if (from == to) return;
            Navigator.pop(context, GraphEdge(id: DateTime.now().microsecondsSinceEpoch.toString(), from: from, to: to, relation: relation, note: note.text.trim(), createdAt: DateTime.now().toUtc()));
          }, child: const Text('Create link')),
        ],
      )),
    );
    note.dispose();
    if (created == null) return;
    try {
      setState(() => _graph.addEdge(created));
      await _persist();
    } catch (error) {
      _message(error.toString());
    }
  }

  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(text: _graph.exportJson()));
    if (mounted) _message('Graph JSON copied to clipboard.');
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    final source = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import graph JSON'),
        content: SizedBox(width: 520, child: TextField(controller: controller, minLines: 8, maxLines: 14, decoration: const InputDecoration(hintText: 'Paste a NeuralLearn graph export here.'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Validate and import')),
        ],
      ),
    );
    final text = source?.trim() ?? '';
    controller.dispose();
    if (text.isEmpty) return;
    try {
      final imported = KnowledgeGraph.importJson(text);
      setState(() => _graph = imported);
      await _persist();
      if (mounted) _message('Imported ${imported.nodeCount} nodes and ${imported.edgeCount} links.');
    } catch (error) {
      _message('Import rejected: $error');
    }
  }

  Future<void> _removeEdge(GraphEdge edge) async {
    setState(() => _graph.removeEdge(edge.id));
    await _persist();
  }

  Future<void> _removeNode(GraphNode node) async {
    setState(() => _graph.removeNode(node.id));
    await _persist();
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  static String _nodeTypeName(GraphNodeType type) => switch (type) {
    GraphNodeType.concept => 'Concept',
    GraphNodeType.document => 'Document',
    GraphNodeType.claim => 'Claim',
    GraphNodeType.evidence => 'Evidence',
    GraphNodeType.person => 'Person',
    GraphNodeType.topic => 'Topic',
  };

  static String _relationName(GraphRelationType type) => switch (type) {
    GraphRelationType.relatesTo => 'Relates to',
    GraphRelationType.supports => 'Supports',
    GraphRelationType.contradicts => 'Contradicts',
    GraphRelationType.derivedFrom => 'Derived from',
    GraphRelationType.mentions => 'Mentions',
    GraphRelationType.authoredBy => 'Authored by',
    GraphRelationType.partOf => 'Part of',
    GraphRelationType.dependsOn => 'Depends on',
  };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final nodes = _graph.nodes.where((node) => query.isEmpty || node.label.toLowerCase().contains(query) || node.description.toLowerCase().contains(query)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Knowledge graph'),
        actions: [
          IconButton(tooltip: 'Import JSON', onPressed: _import, icon: const Icon(Icons.file_open_outlined)),
          IconButton(tooltip: 'Export JSON', onPressed: _export, icon: const Icon(Icons.ios_share)),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _addNode, icon: const Icon(Icons.add), label: const Text('Add node')),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null && _graph.nodeCount == 0
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!)))
          : ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 100), children: [
              Row(children: [
                Expanded(child: _Metric(label: 'Nodes', value: _graph.nodeCount.toString(), icon: Icons.hub_outlined)),
                const SizedBox(width: 10),
                Expanded(child: _Metric(label: 'Links', value: _graph.edgeCount.toString(), icon: Icons.share_outlined)),
              ]),
              const SizedBox(height: 14),
              TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Find a node…')),
              const SizedBox(height: 12),
              SizedBox(height: 48, child: FilledButton.tonalIcon(onPressed: _connectNodes, icon: const Icon(Icons.add_link), label: const Text('Create relationship'))),
              if (_error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
              if (_graph.nodeCount > 0) ...[
                const SizedBox(height: 18),
                Text('Connections overview', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Container(height: 230, decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: .35))), child: ClipRRect(borderRadius: BorderRadius.circular(18), child: CustomPaint(painter: _GraphPainter(nodes: _graph.nodes, edges: _graph.edges), child: const SizedBox.expand()))),
              ],
              const SizedBox(height: 18),
              Text('Nodes', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              if (nodes.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No matching nodes.')))
              else ...nodes.map((node) {
                final links = _graph.edgesFor(node.id);
                return Card(margin: const EdgeInsets.only(top: 8), child: ListTile(
                  leading: CircleAvatar(child: Icon(_nodeIcon(node.type), size: 19)),
                  title: Text(node.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${_nodeTypeName(node.type)} · ${links.length} links${node.description.isEmpty ? '' : '\n${node.description}'}', maxLines: 3, overflow: TextOverflow.ellipsis),
                  isThreeLine: node.description.isNotEmpty,
                  trailing: IconButton(tooltip: 'Delete node and its links', onPressed: () => _removeNode(node), icon: const Icon(Icons.delete_outline)),
                ));
              }),
              const SizedBox(height: 18),
              Text('Relationships', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              if (_graph.edges.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('No relationships yet. Connect nodes to preserve how evidence supports or challenges an idea.'))
              else ..._graph.edges.map((edge) {
                final from = _graph.node(edge.from)?.label ?? 'Missing node';
                final to = _graph.node(edge.to)?.label ?? 'Missing node';
                return ListTile(dense: true, leading: const Icon(Icons.arrow_right_alt), title: Text('$from → $to'), subtitle: Text('${_relationName(edge.relation)}${edge.note.isEmpty ? '' : ' · ${edge.note}'}${edge.confidence == null ? '' : ' · ${(edge.confidence! * 100).round()}% confidence'}'), trailing: IconButton(tooltip: 'Delete relationship', onPressed: () => _removeEdge(edge), icon: const Icon(Icons.close)));
              }),
            ]),
    );
  }

  static IconData _nodeIcon(GraphNodeType type) => switch (type) {
    GraphNodeType.concept => Icons.lightbulb_outline,
    GraphNodeType.document => Icons.description_outlined,
    GraphNodeType.claim => Icons.format_quote,
    GraphNodeType.evidence => Icons.fact_check_outlined,
    GraphNodeType.person => Icons.person_outline,
    GraphNodeType.topic => Icons.topic_outlined,
  };
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [Icon(icon, color: Theme.of(context).colorScheme.primary), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)), Text(label, style: Theme.of(context).textTheme.bodySmall)])])));
}

class _GraphPainter extends CustomPainter {
  const _GraphPainter({required this.nodes, required this.edges});
  final List<GraphNode> nodes;
  final List<GraphEdge> edges;

  @override
  void paint(Canvas canvas, Size size) {
    if (nodes.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width * .38, size.height * .34);
    final positions = <String, Offset>{};
    for (var i = 0; i < nodes.length; i++) {
      final angle = (2 * math.pi * i / nodes.length) - math.pi / 2;
      positions[nodes[i].id] = center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    }
    final line = Paint()..color = const Color(0xFF9BB7B3)..strokeWidth = 1.6;
    for (final edge in edges) {
      final a = positions[edge.from], b = positions[edge.to];
      if (a != null && b != null) canvas.drawLine(a, b, line);
    }
    final nodePaint = Paint()..color = const Color(0xFF376B70);
    final textPainter = TextPainter(textDirection: TextDirection.ltr, textAlign: TextAlign.center);
    for (var i = 0; i < nodes.length; i++) {
      final point = positions[nodes[i].id]!;
      canvas.drawCircle(point, 9, nodePaint);
      textPainter.text = TextSpan(text: nodes[i].label, style: const TextStyle(color: Color(0xFF172A3A), fontSize: 10, fontWeight: FontWeight.w600));
      textPainter.layout(maxWidth: 90);
      final offset = Offset((point.dx - textPainter.width / 2).clamp(0, size.width - textPainter.width).toDouble(), (point.dy + 12).clamp(0, size.height - textPainter.height).toDouble());
      textPainter.paint(canvas, offset);
    }
  }

  @override
  bool shouldRepaint(covariant _GraphPainter oldDelegate) => oldDelegate.nodes != nodes || oldDelegate.edges != edges;
}
