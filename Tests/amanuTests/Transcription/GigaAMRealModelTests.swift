import Foundation
import Testing
@testable import amanu

struct GigaAMRealModelTests {
    /// Opt-in ABI/model smoke test. It catches a framework that compiles but
    /// cannot load the exact GGUF we publish in setup.
    @Test(
        "A published GigaAM GGUF transcribes real audio",
        .enabled(if:
            ProcessInfo.processInfo.environment["AMANU_GIGAAM_GGUF"] != nil
                && ProcessInfo.processInfo.environment["AMANU_GIGAAM_AUDIO"] != nil))
    func publishedModelSmokeTest() async throws {
        let modelPath = ProcessInfo.processInfo.environment["AMANU_GIGAAM_GGUF"]!
        let audioPath = ProcessInfo.processInfo.environment["AMANU_GIGAAM_AUDIO"]!
        let model = URL(fileURLWithPath: modelPath)
        // The manifest the supplied file is, so a v4 GGUF is not checked
        // against v3's digest — the store deletes a file that fails it.
        let manifest = [GigaAMModelStore.v3Manifest, GigaAMModelStore.v4Manifest]
            .first { $0.fileName == model.lastPathComponent } ?? GigaAMModelStore.defaultManifest
        let store = GigaAMModelStore(
            directory: model.deletingLastPathComponent(),
            manifest: .init(
                id: manifest.id,
                fileName: model.lastPathComponent,
                revision: manifest.revision,
                downloadURL: manifest.downloadURL,
                expectedBytes: manifest.expectedBytes,
                sha256: manifest.sha256)) { _, _, _ in
                    Issue.record("the supplied real model must not download")
                }
        let engine = GigaAMEngine(modelStore: store)
        try await engine.prepare()

        let segments = try await engine.transcribe(URL(fileURLWithPath: audioPath))
        print("\(manifest.id): \(segments.map(\.text).joined(separator: " "))")

        #expect(!segments.isEmpty)
        #expect(segments.contains { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty })
        await engine.release()
    }
}
