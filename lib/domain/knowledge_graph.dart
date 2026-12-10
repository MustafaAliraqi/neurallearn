import 'dart:convert';

enum GraphNodeType { concept, document, claim, evidence, person, topic }
enum GraphRelationType {
  relatesTo,
  supports,
  contradicts,
  derivedFrom,
  mentions,
  authoredBy,
  partOf,
  dependsOn,
}

class GraphNode {
  const GraphNode({
    required this.id,
    required this.type,
    required this.label,
    this.description = '',
    this.sourceUri,
    this.documentHash,
    this.anchor,
    this.metadata = const {},
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final GraphNodeType type;
  final String label;
  final String description;
  final String? sourceUri;
  final String? documentHash;
  final String? anchor;
  final Map<String, Object?> metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  GraphNode copyWith({
    GraphNodeType? type,
    String? label,
    String? description,
    String? sourceUri,
    String? documentHash,
    String? anchor,
    Map<String, Object?>? metadata,
    DateTime? updatedAt,
  }) => GraphNode(
    id: id,
    type: type ?? this.type,
    label: label ?? this.label,
    description: description ?? this.description,
    sourceUri: sourceUri ?? this.sourceUri,
    documentHash: documentHash ?? this.documentHash,
    anchor: anchor ?? this.anchor,
    metadata: metadata ?? this.metadata,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'label': label,
    'description': description,
    'sourceUri': sourceUri,
    'documentHash': documentHash,
    'anchor': anchor,
    'metadata': metadata,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  factory GraphNode.fromJson(Map<String, Object?> json) => GraphNode(
    id: json['id']! as String,
    type: GraphNodeType.values.byName(json['type']! as String),
    label: json['label']! as String,
    description: json['description'] as String? ?? '',
    sourceUri: json['sourceUri'] as String?,
    documentHash: json['documentHash'] as String?,
    anchor: json['anchor'] as String?,
    metadata: Map<String, Object?>.from(
      json['metadata'] as Map? ?? const {},
    ),
    createdAt: DateTime.parse(json['createdAt']! as String),
    updatedAt: DateTime.parse(json['updatedAt']! as String),
  );
}

class GraphEdge {
  const GraphEdge({
    required this.id,
    required this.from,
    required this.to,
    required this.relation,
    this.note = '',
    this.sourceNodeId,
    this.confidence,
    required this.createdAt,
  });

  final String id;
  final String from;
  final String to;
  final GraphRelationType relation;
  final String note;
  final String? sourceNodeId;
  final double? confidence;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'from': from,
    'to': to,
    'relation': relation.name,
    'note': note,
    'sourceNodeId': sourceNodeId,
    'confidence': confidence,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory GraphEdge.fromJson(Map<String, Object?> json) => GraphEdge(
    id: json['id']! as String,
    from: json['from']! as String,
    to: json['to']! as String,
    relation: GraphRelationType.values.byName(
      json['relation']! as String,
    ),
    note: json['note'] as String? ?? '',
    sourceNodeId: json['sourceNodeId'] as String?,
    confidence: (json['confidence'] as num?)?.toDouble(),
    createdAt: DateTime.parse(json['createdAt']! as String),
  );
}

class KnowledgeGraph {
  KnowledgeGraph({
    Iterable<GraphNode> nodes = const [],
    Iterable<GraphEdge> edges = const [],
  }) : _nodes = {for (final node in nodes) node.id: node},
       _edges = {for (final edge in edges) edge.id: edge};

  final Map<String, GraphNode> _nodes;
  final Map<String, GraphEdge> _edges;

  List<GraphNode> get nodes => List.unmodifiable(_nodes.values);
  List<GraphEdge> get edges => List.unmodifiable(_edges.values);
  int get nodeCount => _nodes.length;
  int get edgeCount => _edges.length;

  GraphNode? node(String id) => _nodes[id];
  GraphEdge? edge(String id) => _edges[id];

  void addNode(GraphNode node) {
    if (node.id.trim().isEmpty || node.label.trim().isEmpty) {
      throw ArgumentError('Node ID and label must not be empty.');
    }
    if (_nodes.containsKey(node.id)) {
      throw StateError('A node with ID "${node.id}" already exists.');
    }
    _nodes[node.id] = node;
  }

  void updateNode(GraphNode node) {
    if (!_nodes.containsKey(node.id)) {
      throw StateError('Cannot update a node that does not exist.');
    }
    if (node.label.trim().isEmpty) {
      throw ArgumentError('Node label must not be empty.');
    }
    _nodes[node.id] = node;
  }

  void removeNode(String id) {
    _nodes.remove(id);
    _edges.removeWhere(
      (_, edge) => edge.from == id || edge.to == id || edge.sourceNodeId == id,
    );
  }

  void addEdge(GraphEdge edge) {
    if (!_nodes.containsKey(edge.from) || !_nodes.containsKey(edge.to)) {
      throw StateError('Both endpoints must exist before adding an edge.');
    }
    if (edge.from == edge.to) {
      throw ArgumentError('Self-referencing edges are not allowed.');
    }
    if (_edges.containsKey(edge.id)) {
      throw StateError('An edge with ID "${edge.id}" already exists.');
    }
    if (edge.confidence != null &&
        (edge.confidence! < 0 || edge.confidence! > 1)) {
      throw ArgumentError('Confidence must be between 0 and 1.');
    }
    if (edge.sourceNodeId != null &&
        !_nodes.containsKey(edge.sourceNodeId)) {
      throw StateError('The edge source node does not exist.');
    }
    _edges[edge.id] = edge;
  }

  void removeEdge(String id) => _edges.remove(id);

  List<GraphEdge> edgesFor(String nodeId) => _edges.values
      .where((edge) => edge.from == nodeId || edge.to == nodeId)
      .toList(growable: false);

  List<GraphNode> neighbors(String nodeId) {
    final ids = <String>{};
    for (final edge in edgesFor(nodeId)) {
      ids.add(edge.from == nodeId ? edge.to : edge.from);
    }
    return ids.map((id) => _nodes[id]!).toList(growable: false);
  }

  List<GraphNode> search(String query, {GraphNodeType? type}) {
    final normalized = query.trim().toLowerCase();
    return _nodes.values.where((node) {
      if (type != null && node.type != type) return false;
      if (normalized.isEmpty) return true;
      return node.label.toLowerCase().contains(normalized) ||
          node.description.toLowerCase().contains(normalized);
    }).toList(growable: false);
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': 1,
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
    'nodes': _nodes.values.map((node) => node.toJson()).toList(),
    'edges': _edges.values.map((edge) => edge.toJson()).toList(),
  };

  String exportJson({bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJson())
      : jsonEncode(toJson());

  factory KnowledgeGraph.fromJson(Map<String, Object?> json) {
    final version = json['schemaVersion'] as int? ?? 1;
    if (version != 1) {
      throw FormatException('Unsupported graph schema version: $version');
    }
    final graph = KnowledgeGraph(
      nodes: (json['nodes'] as List? ?? const []).map(
        (item) => GraphNode.fromJson(
          Map<String, Object?>.from(item as Map),
        ),
      ),
    );
    for (final item in json['edges'] as List? ?? const []) {
      graph.addEdge(
        GraphEdge.fromJson(Map<String, Object?>.from(item as Map)),
      );
    }
    return graph;
  }

  factory KnowledgeGraph.importJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Graph export must be a JSON object.');
    }
    return KnowledgeGraph.fromJson(Map<String, Object?>.from(decoded));
  }
}
