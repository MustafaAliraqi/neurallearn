# NeuralLearn

NeuralLearn is a cross-platform, local-first knowledge and evidence graph. It is a standalone application, separate from Readlight.

## Targets

- Android
- iOS (unsigned CI build; requires signing for installation/distribution)
- Windows
- macOS

## Implemented foundation

- Responsive Flutter workspace.
- Local entries for documents, concepts, and evidence.
- Search and type filters.
- Typed graph nodes and directed relationships.
- Relationship integrity checks (no dangling endpoints or self-links).
- Neighbor and incident-edge lookup.
- Text search by node label and description.
- Versioned JSON graph import/export.
- Automated analysis, tests, and native build jobs.

## Knowledge graph model

A node can represent a concept, document, claim, evidence item, person, or topic. Edges are typed and directional: supports, contradicts, derived-from, mentions, authored-by, part-of, depends-on, and relates-to.

Evidence should remain traceable. Document nodes reserve fields for a content hash and a stable passage anchor; claim/evidence nodes can link back to the source document. The graph core is pure Dart and does not depend on Flutter UI or a particular database.

## Architecture principles

1. **Local-first:** user data stays on-device unless the user configures an external service.
2. **Evidence provenance:** generated claims must be linked to source passages and clearly distinguished from model inference.
3. **Provider-neutral AI:** model providers are adapters, not hard-coded dependencies.
4. **MCP and OAuth:** tool access and account authorization are separate, explicit integrations.
5. **Portability:** versioned JSON exports and stable IDs reduce lock-in.
6. **Separation from Readlight:** NeuralLearn owns knowledge organization; reader integrations can exchange document IDs, text blocks, anchors, annotations, and reading position through a shared contract.

## Not yet implemented

This repository is an actively developed foundation, not a claim that every planned capability is complete. Full document extraction (PDF/Office/web), OCR, semantic embeddings/vector retrieval, interactive graph visualization, cloud sync, encrypted backups, AI agents, provider settings, MCP clients, and OAuth flows still require implementation and end-to-end validation. No cloud AI calls are made by the current app.

## Development

Requires Flutter stable.

```sh
flutter create . --platforms=android,ios,windows,macos --org com.neurallearn
flutter pub get
flutter analyze
flutter test
flutter run
```
