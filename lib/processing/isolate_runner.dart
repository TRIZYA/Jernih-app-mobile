import 'dart:isolate';

import '../engines/classic_engine.dart';
import '../engines/upscale_engine.dart';

class ProcessCancelledException implements Exception {
  const ProcessCancelledException();

  @override
  String toString() => 'Pemrosesan dibatalkan.';
}

class IsolateRunner {
  IsolateRunner({required this.engine});

  final UpscaleEngine engine;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
  }

  Future<UpscaleResult> run(
    UpscaleRequest request, {
    void Function(UpscaleProgress progress)? onProgress,
  }) async {
    _cancelled = false;

    final receivePort = ReceivePort();
    final isolate = await Isolate.spawn<_IsolateJob>(
      _runInIsolate,
      _IsolateJob(request: request, sendPort: receivePort.sendPort),
      onError: receivePort.sendPort,
      onExit: receivePort.sendPort,
    );

    try {
      await for (final message in receivePort) {
        if (_cancelled) {
          isolate.kill(priority: Isolate.immediate);
          throw const ProcessCancelledException();
        }

        if (message is UpscaleProgress) {
          onProgress?.call(message);
        } else if (message is UpscaleResult) {
          isolate.kill(priority: Isolate.immediate);
          return message;
        } else if (message is List) {
          isolate.kill(priority: Isolate.immediate);
          throw StateError('Inferensi gagal: ${message.join(' ')}');
        }
      }
      throw StateError('Isolate berhenti tanpa menghasilkan hasil.');
    } finally {
      receivePort.close();
    }
  }

  static void _runInIsolate(_IsolateJob job) {
    ClassicEngine()
        .upscale(
          job.request,
          onProgress: (progress) => job.sendPort.send(progress),
        )
        .then((result) => job.sendPort.send(result))
        .catchError((Object error) => job.sendPort.send([error.toString()]));
  }
}

class _IsolateJob {
  const _IsolateJob({required this.request, required this.sendPort});

  final UpscaleRequest request;
  final SendPort sendPort;
}
