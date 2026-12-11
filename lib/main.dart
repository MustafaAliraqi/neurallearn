// Flutter 3.50 temporarily deprecates the Material library during its package migration.
// Keep the stable cross-platform Material API until the replacement reaches stable parity.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'presentation/graph_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NeuralLearnApp());
}

class NeuralLearnApp extends StatelessWidget {
  const NeuralLearnApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF172A3A);
    const canvas = Color(0xFFF5F7F8);
    return MaterialApp(
      title: 'NeuralLearn',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF376B70), brightness: Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: canvas, foregroundColor: ink, elevation: 0),
        cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE7ECEE)))),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: const Color(0xFFF5F7F8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
      ),
      home: const WorkspaceScreen(),
    );
  }
}

enum EntryKind { document, concept, evidence }

class KnowledgeEntry {
  const KnowledgeEntry({required this.id, required this.title, required this.content, required this.kind, required this.createdAt, this.source = ''});
  final String id;
  final String title;
  final String content;
  final EntryKind kind;
  final DateTime createdAt;
  final String source;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'content': content, 'kind': kind.name, 'createdAt': createdAt.toIso8601String(), 'source': source};
  factory KnowledgeEntry.fromJson(Map<String, dynamic> json) => KnowledgeEntry(
    id: json['id'] as String,
    title: json['title'] as String,
    content: json['content'] as String? ?? '',
    kind: EntryKind.values.firstWhere((e) => e.name == json['kind'], orElse: () => EntryKind.concept),
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    source: json['source'] as String? ?? '',
  );
}

class EntryStore {
  static const _key = 'neurallearn.entries.v1';
  Future<List<KnowledgeEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List).map((e) => KnowledgeEntry.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    } catch (_) {
      return [];
    }
  }
  Future<void> save(List<KnowledgeEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(entries.map((e) => e.toJson()).toList()));
  }
}

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({super.key});
  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  final _store = EntryStore();
  final _search = TextEditingController();
  List<KnowledgeEntry> _entries = [];
  bool _loading = true;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  Future<void> _load() async {
    final items = await _store.load();
    if (!mounted) return;
    setState(() { _entries = items; _loading = false; });
  }

  List<KnowledgeEntry> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _entries.where((e) {
      final typeMatch = _filter == 'all' || e.kind.name == _filter;
      final textMatch = q.isEmpty || e.title.toLowerCase().contains(q) || e.content.toLowerCase().contains(q) || e.source.toLowerCase().contains(q);
      return typeMatch && textMatch;
    }).toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _addEntry() async {
    final title = TextEditingController();
    final content = TextEditingController();
    final source = TextEditingController();
    EntryKind kind = EntryKind.concept;
    final result = await showDialog<KnowledgeEntry>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, refresh) => AlertDialog(
        title: const Text('Add to your knowledge base'),
        content: SizedBox(width: 440, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, autofocus: true, decoration: const InputDecoration(labelText: 'Title', hintText: 'A clear name for this item')),
          const SizedBox(height: 12),
          DropdownButtonFormField<EntryKind>(initialValue: kind, decoration: const InputDecoration(labelText: 'Entry type'), items: EntryKind.values.map((k) => DropdownMenuItem(value: k, child: Text(_kindName(k)))).toList(), onChanged: (v) => refresh(() => kind = v ?? EntryKind.concept)),
          const SizedBox(height: 12),
          TextField(controller: content, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Notes', hintText: 'What do you want to remember?')),
          const SizedBox(height: 12),
          TextField(controller: source, decoration: const InputDecoration(labelText: 'Source (optional)', hintText: 'URL, book, page, paper…')),
        ]))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () {
            final name = title.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, KnowledgeEntry(id: DateTime.now().microsecondsSinceEpoch.toString(), title: name, content: content.text.trim(), kind: kind, createdAt: DateTime.now(), source: source.text.trim()));
          }, child: const Text('Save entry')),
        ],
      )),
    );
    title.dispose(); content.dispose(); source.dispose();
    if (result == null) return;
    final updated = [result, ..._entries];
    await _store.save(updated);
    if (mounted) setState(() => _entries = updated);
  }

  Future<void> _delete(KnowledgeEntry entry) async {
    final updated = _entries.where((e) => e.id != entry.id).toList();
    await _store.save(updated);
    if (mounted) setState(() => _entries = updated);
  }

  static String _kindName(EntryKind kind) => switch (kind) { EntryKind.document => 'Document', EntryKind.concept => 'Concept', EntryKind.evidence => 'Evidence' };
  static IconData _kindIcon(EntryKind kind) => switch (kind) { EntryKind.document => Icons.description_outlined, EntryKind.concept => Icons.hub_outlined, EntryKind.evidence => Icons.fact_check_outlined };

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final docs = _entries.where((e) => e.kind == EntryKind.document).length;
    final concepts = _entries.where((e) => e.kind == EntryKind.concept).length;
    final evidence = _entries.where((e) => e.kind == EntryKind.evidence).length;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [Container(width: 34, height: 34, decoration: BoxDecoration(color: const Color(0xFFDFEBE9), borderRadius: BorderRadius.circular(11)), child: const Icon(Icons.account_tree_rounded, color: Color(0xFF376B70), size: 20)), const SizedBox(width: 10), const Text('NeuralLearn', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -.4))]),
        actions: [IconButton(tooltip: 'Knowledge graph', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GraphScreen())), icon: const Icon(Icons.hub_outlined)), Padding(padding: const EdgeInsets.only(right: 16), child: FilledButton.icon(onPressed: _addEntry, icon: const Icon(Icons.add, size: 18), label: const Text('New entry')))],
      ),
      body: SafeArea(child: _loading ? const Center(child: CircularProgressIndicator()) : Center(
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 32), children: [
          Text('YOUR KNOWLEDGE WORKSPACE', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: const Color(0xFF668080), letterSpacing: 1.5, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Make connections.\nUnderstand more.', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.12, color: const Color(0xFF172A3A), letterSpacing: -1)),
          const SizedBox(height: 10),
          Text('Collect ideas, documents, and evidence in one place.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: const Color(0xFF718087))),
          const SizedBox(height: 24),
          GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), crossAxisCount: wide ? 3 : 1, childAspectRatio: wide ? 2.9 : 4.2, crossAxisSpacing: 12, mainAxisSpacing: 10, children: [
            _StatCard(label: 'Documents', value: '$docs', icon: Icons.description_outlined),
            _StatCard(label: 'Concepts', value: '$concepts', icon: Icons.hub_outlined),
            _StatCard(label: 'Evidence items', value: '$evidence', icon: Icons.fact_check_outlined),
          ]),
          const SizedBox(height: 26),
          Row(children: [Text('Knowledge library', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)), const Spacer(), Text('${_entries.length} entries', style: const TextStyle(color: Color(0xFF718087), fontSize: 13))]),
          const SizedBox(height: 12),
          TextField(controller: _search, decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search titles, notes, and sources…')),
          const SizedBox(height: 12),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            _FilterChip(label: 'All', selected: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
            _FilterChip(label: 'Documents', selected: _filter == 'document', onTap: () => setState(() => _filter = 'document')),
            _FilterChip(label: 'Concepts', selected: _filter == 'concept', onTap: () => setState(() => _filter = 'concept')),
            _FilterChip(label: 'Evidence', selected: _filter == 'evidence', onTap: () => setState(() => _filter = 'evidence')),
          ])),
          const SizedBox(height: 8),
          if (_visible.isEmpty) _EmptyState(hasEntries: _entries.isNotEmpty, onAdd: _addEntry)
          else ..._visible.map((entry) => Card(
            margin: const EdgeInsets.only(bottom: 9),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFFEDF3F2), borderRadius: BorderRadius.circular(13)), child: Icon(_kindIcon(entry.kind), color: const Color(0xFF376B70))),
              title: Text(entry.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Padding(padding: const EdgeInsets.only(top: 5), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (entry.content.isNotEmpty) Text(entry.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF718087))),
                if (entry.source.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(entry.source, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF568080), fontSize: 12))),
                Padding(padding: const EdgeInsets.only(top: 6), child: Text(_kindName(entry.kind), style: const TextStyle(fontSize: 11, color: Color(0xFF849197)))),
              ])),
              trailing: IconButton(tooltip: 'Delete entry', icon: const Icon(Icons.delete_outline, color: Color(0xFF9A7777)), onPressed: () => _delete(entry)),
              onTap: () => showDialog(context: context, builder: (context) => AlertDialog(title: Text(entry.title), content: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text(_kindName(entry.kind), style: const TextStyle(color: Color(0xFF568080))), const SizedBox(height: 12), Text(entry.content.isEmpty ? 'No notes yet.' : entry.content), if (entry.source.isNotEmpty) ...[const SizedBox(height: 16), const Text('SOURCE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF718087))), const SizedBox(height: 4), SelectableText(entry.source)]])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])),
            ),
          )),
          const SizedBox(height: 12),
          const Text('Your entries are stored locally on this device. Cloud sync and AI-assisted linking will be added as separate, opt-in services.', style: TextStyle(color: Color(0xFF8A969B), fontSize: 12, height: 1.5)),
        ])),
      )),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13), child: Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFEDF3F2), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: const Color(0xFF376B70), size: 20)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 21, color: Color(0xFF172A3A))), Text(label, style: const TextStyle(color: Color(0xFF718087), fontSize: 12))]))])));
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(right: 7), child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap(), showCheckmark: false, selectedColor: const Color(0xFFDDEAE7), backgroundColor: Colors.white, side: BorderSide(color: selected ? const Color(0xFFB7CECA) : const Color(0xFFE7ECEE))));
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.hasEntries, required this.onAdd});
  final bool hasEntries;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20), child: Column(children: [const Icon(Icons.account_tree_outlined, size: 36, color: Color(0xFF78918F)), const SizedBox(height: 12), Text(hasEntries ? 'No matching entries' : 'Start building your knowledge graph', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 6), Text(hasEntries ? 'Try another search or filter.' : 'Add a concept, document, or piece of evidence.', style: const TextStyle(color: Color(0xFF718087))), if (!hasEntries) ...[const SizedBox(height: 16), FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Create first entry'))]])));
}
