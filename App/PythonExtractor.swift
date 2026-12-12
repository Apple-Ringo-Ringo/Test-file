import Foundation
import Python

/// 埋め込みCPython + yt-dlp (python_app/resolver.py) で形式URLを解決する。
final class PythonExtractor: Extractor {
    private static var initialized = false
    private static let lock = NSLock()

    func resolve(sourceURL: String, maxHeight: Int) async throws -> ResolvedMedia {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    continuation.resume(returning: try Self.resolveSync(
                        sourceURL: sourceURL, maxHeight: maxHeight))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private static func initializeIfNeeded() throws {
        lock.lock()
        defer { lock.unlock() }
        guard !initialized else { return }

        guard let resourcePath = Bundle.main.resourcePath else {
            throw ExtractorError.pythonUnavailable("resourcePathなし")
        }
        let pythonHome = resourcePath + "/python"
        let stdlib = pythonHome + "/lib/python3.13"
        let pythonPath = [
            stdlib,
            stdlib + "/lib-dynload",
            resourcePath + "/app_packages",
            resourcePath + "/python_app",
        ].joined(separator: ":")

        setenv("PYTHONHOME", pythonHome, 1)
        setenv("PYTHONPATH", pythonPath, 1)
        setenv("PYTHONDONTWRITEBYTECODE", "1", 1)
        setenv("SSL_CERT_FILE", resourcePath + "/app_packages/certifi/cacert.pem", 1)
        if let documents = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask).first {
            setenv("HOME", documents.path, 1)
        }

        var preConfig = PyPreConfig()
        PyPreConfig_InitPythonConfig(&preConfig)
        preConfig.utf8_mode = 1
        var status = Py_PreInitialize(&preConfig)
        guard PyStatus_Exception(status) == 0 else {
            throw ExtractorError.pythonUnavailable("Py_PreInitialize失敗")
        }

        var config = PyConfig()
        PyConfig_InitPythonConfig(&config)
        config.buffered_stdio = 0
        config.write_bytecode = 0
        config.install_signal_handlers = 1
        status = Py_InitializeFromConfig(&config)
        PyConfig_Clear(&config)
        guard PyStatus_Exception(status) == 0 else {
            throw ExtractorError.pythonUnavailable("Py_InitializeFromConfig失敗")
        }
        initialized = true
    }

    private static func resolveSync(sourceURL: String, maxHeight: Int) throws -> ResolvedMedia {
        try initializeIfNeeded()

        let gil = PyGILState_Ensure()
        defer { PyGILState_Release(gil) }

        guard let module = PyImport_ImportModule("resolver") else {
            throw ExtractorError.pythonFailed(lastPythonError())
        }
        defer { Py_DecRef(module) }

        guard let function = PyObject_GetAttrString(module, "resolve") else {
            throw ExtractorError.pythonFailed(lastPythonError())
        }
        defer { Py_DecRef(function) }

        guard let urlArg = PyUnicode_FromString(sourceURL),
              let heightArg = PyLong_FromLong(maxHeight),
              let args = PyTuple_New(2) else {
            throw ExtractorError.pythonFailed(lastPythonError())
        }
        PyTuple_SetItem(args, 0, urlArg)     // 参照を盗む
        PyTuple_SetItem(args, 1, heightArg)  // 参照を盗む
        defer { Py_DecRef(args) }

        guard let result = PyObject_CallObject(function, args) else {
            throw ExtractorError.pythonFailed(lastPythonError())
        }
        defer { Py_DecRef(result) }

        guard let cString = PyUnicode_AsUTF8(result) else {
            throw ExtractorError.pythonFailed("resolverの戻り値が文字列でない")
        }
        let json = String(cString: cString)

        struct Payload: Decodable {
            var title: String
            var video_url: String
            var audio_url: String?
            var headers: [String: String]?
        }
        guard let data = json.data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data),
              let videoURL = URL(string: payload.video_url) else {
            throw ExtractorError.pythonFailed("resolverの戻り値を解釈できない: \(json.prefix(200))")
        }
        return ResolvedMedia(
            title: payload.title,
            videoURL: videoURL,
            audioURL: payload.audio_url.flatMap { URL(string: $0) },
            headers: payload.headers ?? [:])
    }

    private static func lastPythonError() -> String {
        var type: UnsafeMutablePointer<PyObject>?
        var value: UnsafeMutablePointer<PyObject>?
        var traceback: UnsafeMutablePointer<PyObject>?
        PyErr_Fetch(&type, &value, &traceback)
        defer {
            Py_XDECREF(type)
            Py_XDECREF(value)
            Py_XDECREF(traceback)
        }
        guard let value, let text = PyObject_Str(value),
              let cString = PyUnicode_AsUTF8(text) else {
            return "不明なPythonエラー"
        }
        let message = String(cString: cString)
        Py_DecRef(text)
        return message
    }
}
