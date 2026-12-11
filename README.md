# NeuralLearn

NeuralLearn is a cross-platform, local-first knowledge and evidence workspace. It is a standalone application, separate from Readlight.

## Platform targets

- Android
- iOS (unsigned build; requires signing for installation/distribution)
- Windows
- macOS

## Available in the current app

- Responsive Flutter workspace for collecting concepts, documents, and evidence records.
- Local entry creation, detail view, deletion, search, and type filters.
- A separate interactive knowledge-graph screen.
- Typed graph nodes: concepts, documents, claims, evidence, people, and topics.
- Directed relationships: supports, contradicts, derived-from, mentions, authored-by, part-of, depends-on, and relates-to.
- Relationship creation with explanatory notes; graph integrity validation.
- Local graph persistence through the current SharedPreferences adapter.
- Search and a visual overview of graph nodes and links.
- Versioned JSON graph import/export through the clipboard.
- Automated Dart analysis, unit/widget tests, and native platform build workflows.

## Evidence model

Graph nodes can carry a source URI, document content hash, stable passage anchor, and metadata. Edges can carry a confidence value and point to a source node. The graph core validates endpoints, duplicate IDs, self-links, and confidence bounds. Imported graph JSON is validated before replacing the current graph.

## Architecture principles

1. **Local-first:** current entries and graph data are stored on-device. No cloud service is contacted automatically.
2. **Evidence provenance:** relationships preserve how claims, sources, and evidence connect. Model-generated assertions must be distinguishable from sourced facts.
3. **Provider-neutral AI:** future model providers belong behind adapters, not hard-coded dependencies.
4. **MCP and OAuth are separate:** MCP provides tool/context integration; OAuth authorizes user-approved access to external accounts.
5. **Portability:** versioned JSON exports and stable identifiers reduce lock-in.
6. **Separate from Readlight:** NeuralLearn owns knowledge organization. Reader integrations can exchange document IDs, text blocks, anchors, annotations, and reading position through a shared contract.

## Current limitations — not represented as completed features

The present release foundation is not yet the full envisioned research platform. These capabilities still need implementation and end-to-end validation:

- PDF, DOCX, web-page and academic-document ingestion and structured extraction.
- OCR for scanned documents.
- Full-text document library with page/paragraph anchors and SHA-256 manifests.
- Semantic embeddings, vector retrieval, and hybrid keyword/semantic search.
- Automatic cross-document entity and concept linking.
- AI-assisted claim extraction, contradiction analysis, and agent workflows.
- Configurable cloud AI providers, API-key handling, MCP client, and OAuth account connections.
- Encrypted backups, sync, conflict resolution, and multi-device collaboration.
- Accessibility/localization polish, onboarding, and signed store distribution.

The current graph persistence adapter uses SharedPreferences and is intended for an early local dataset; it should be migrated to a transactional database before very large graphs or document corpora are stored.

## Development

Requires Flutter stable.

```sh
flutter create . --platforms=android,ios,windows,macos --org com.neurallearn
flutter pub get
flutter analyze
flutter test
flutter run
```

## CI and releases

Pushes to `main` run analysis, tests, and platform builds. Pushing a `v*` tag starts the release workflow, which packages Android APK, unsigned iOS app, macOS app, and Windows app into a GitHub Release. iOS and macOS packages are unsigned; Apple signing credentials are not included in this repository.
