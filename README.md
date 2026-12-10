# NeuralLearn

NeuralLearn is a cross-platform, local-first knowledge workspace. It is designed to grow into a document graph and evidence graph: ideas, source documents, claims, and evidence should be connected with traceable provenance.

## Platforms

- Android
- iOS (unsigned CI build; distribution requires signing)
- Windows
- macOS

The Flutter project is generated in CI for the requested native targets. This keeps the initial repository focused on the shared Dart application while still producing native builds.

## Current foundation (0.1.0)

- Responsive Flutter workspace for mobile and desktop.
- Local knowledge entries: documents, concepts, and evidence.
- Local persistence on the device.
- Search across titles, notes, and source references.
- Type filters and entry details.
- CI analysis, tests, and platform build artifacts.

## Architecture direction

1. **Knowledge core:** platform-independent entities, stable IDs, relationships, and graph operations.
2. **Document intelligence:** PDF, Word, web pages, academic sources, and scanned documents (OCR).
3. **Evidence graph:** claims linked to source passages, page/paragraph anchors, and provenance.
4. **Retrieval:** lexical and semantic search across the user's own library.
5. **AI orchestration:** provider-neutral agents, with explicit source grounding and user approval for external processing.
6. **Hybrid execution:** local-first storage and processing where practical; optional cloud APIs and MCP integrations for heavier tasks.
7. **Portability:** exportable knowledge data and stable document identity/anchors.

## Privacy and data

The current app stores entries locally using platform preferences. It does not upload user content, call an AI provider, or perform cloud synchronization. Those capabilities are intentionally not implied by the initial UI and will be introduced only with explicit configuration.

## Development

Requires the Flutter stable SDK.

```sh
flutter create . --platforms=android,ios,windows,macos --org com.neurallearn
flutter pub get
flutter analyze
flutter test
flutter run
```

## Roadmap

- [ ] Durable database and migrations (replace preferences for production-scale libraries).
- [ ] Document import and extraction.
- [ ] Stable document manifests, hashes, and passage anchors.
- [ ] Explicit graph relationships and visualization.
- [ ] Evidence-backed AI workflows and provider settings.
- [ ] Encrypted backup, sync, and portable export.
