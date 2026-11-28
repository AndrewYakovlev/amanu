import Foundation

/// The revision-pinned GigaAM model consumed by transcribe.cpp: v3 unless
/// `transcription.gigaam_model` asks for v4.
/// Downloading, verifying and sharing it is `VerifiedModelStore`'s job.
struct GigaAMModelStore: Sendable {
    typealias Manifest = VerifiedModelStore.Manifest
    typealias Progress = VerifiedModelStore.Progress
    typealias Error = VerifiedModelStore.Error
    typealias ProgressHandler = VerifiedModelStore.ProgressHandler
    typealias Downloader = VerifiedModelStore.Downloader

    // Handy defaults to Q8_0. It keeps the CTC decoder fast while preserving
    // punctuation and Cyrillic casing, and is still only 259.5 MiB.
    static let v3Manifest = Manifest(
        id: "gigaam-v3-e2e-ctc-q8_0",
        fileName: "gigaam-v3-e2e-ctc-Q8_0.gguf",
        revision: "075dff81f843cf23d22b4ce943ffdc4dd8650cd7",
        downloadURL: URL(string:
            "https://huggingface.co/handy-computer/gigaam-v3-e2e-ctc-gguf/resolve/075dff81f843cf23d22b4ce943ffdc4dd8650cd7/gigaam-v3-e2e-ctc-Q8_0.gguf?download=true"
        )!,
        expectedBytes: 272_151_136,
        sha256: "9ccce4750dc813a493d96ca15ee251712bedec15ac9a02fa3d2bd732f08ae5eb")

    // Experimental. GigaAM-v4 is a Zapformer encoder that no released
    // transcribe.cpp can load yet: this GGUF is the candidate from the port
    // proposed in handy-computer/transcribe.cpp#279, and it only runs in an
    // app built with that port's framework (`make app TRANSCRIBE_FW=…`).
    // shortcut: a contributor's repository, until Handy publishes canonical v4 GGUFs.
    static let v4Manifest = Manifest(
        id: "gigaam-v4-e2e-rnnt-q8_0",
        fileName: "gigaam-v4-e2e-rnnt-Q8_0.gguf",
        revision: "2a312d783963ca3433768281faea00cdcf2569c5",
        downloadURL: URL(string:
            "https://huggingface.co/70sh1/gigaam-v4-e2e-rnnt-gguf/resolve/2a312d783963ca3433768281faea00cdcf2569c5/gigaam-v4-e2e-rnnt-Q8_0.gguf?download=true"
        )!,
        expectedBytes: 255_076_352,
        sha256: "debd6179b9948beba5c60c0944285e577f732610dd50dee1233884e4b46e3e29")

    /// The model the configuration asks for, read whenever a store is made:
    /// an open setup window and an engine already prepared keep the one they
    /// started with.
    static var defaultManifest: Manifest {
        Config.gigaAMModel() == "v4" ? v4Manifest : v3Manifest
    }

    static var advertisedDownloadBytes: Int64 { defaultManifest.expectedBytes }

    private let store: VerifiedModelStore

    init(
        directory: URL = Home.current.url
            .appendingPathComponent("Library/Application Support/amanu/models/gigaam", isDirectory: true),
        manifest: Manifest = GigaAMModelStore.defaultManifest,
        downloader: @escaping Downloader = { try await ModelDownloader.download(source: $0, partial: $1, progress: $2) }
    ) {
        store = VerifiedModelStore(directory: directory, manifest: manifest, downloader: downloader)
    }

    var directory: URL { store.directory }
    var manifest: Manifest { store.manifest }
    var modelURL: URL { store.modelURL }
    var partialURL: URL { store.partialURL }
    var bytesOnDisk: Int { store.bytesOnDisk }

    func download(progress: @escaping ProgressHandler = { _ in }) async throws -> URL {
        try await store.download(progress: progress)
    }

    func delete() throws { try store.delete() }
}
