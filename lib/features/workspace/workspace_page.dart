import 'dart:isolate';
import 'dart:typed_data';
import 'dart:io';

import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

import '../compare/compare_slider.dart';
import '../../engines/classic_engine.dart';
import '../../engines/engine_selector.dart';
import '../../engines/upscale_engine.dart';
import '../../processing/isolate_runner.dart';
import '../../processing/image_analysis.dart';

enum _ExportFormat { png, jpeg, webp }

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  final _picker = ImagePicker();
  final _runner = IsolateRunner(engine: ClassicEngine());
  final _engineSelector = EngineSelector();

  Uint8List? _sourceBytes;
  Uint8List? _resultBytes;
  int _sourceWidth = 0;
  int _sourceHeight = 0;
  int _resultWidth = 0;
  int _resultHeight = 0;
  int _sourceSize = 0;
  int _resultSize = 0;
  int _scale = 2;
  int _jpegQuality = 90;
  _ExportFormat _exportFormat = _ExportFormat.png;
  UpscalePreset _preset = UpscalePreset.photo;
  double _noiseReduction = 0;
  double _sharpness = 35;
  double _contrast = 5;
  ImageAnalysis? _imageAnalysis;
  bool _loadingImage = false;
  bool _compareZoomed = false;
  UpscaleMode _mode = UpscaleMode.classic;
  bool _processing = false;
  double _progress = 0;
  String? _message;
  String _activeEngine = 'Cadangan klasik';
  bool _ocrRunning = false;
  String? _ocrSummary;

  Future<void> _pickImage(ImageSource source) async {
    setState(() => _loadingImage = true);
    try {
      final file = await _picker.pickImage(source: source);
      if (file == null) {
        setState(() => _loadingImage = false);
        return;
      }
      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);
      if (image == null) {
        setState(() {
          _loadingImage = false;
          _message = 'File gambar tidak dapat dibaca.';
        });
        return;
      }
      setState(() {
        _loadingImage = false;
        _sourceBytes = bytes;
        _sourceWidth = image.width;
        _sourceHeight = image.height;
        _sourceSize = bytes.length;
        _resultBytes = null;
        _compareZoomed = false;
        _message = null;
        _imageAnalysis = analyzeImageForSuggestion(image);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gambar berhasil dimuat.')),
        );
      }
    } catch (error) {
      setState(() {
        _loadingImage = false;
        _message = 'Gagal memilih gambar: $error';
      });
    }
  }

  Future<void> _process() async {
    final source = _sourceBytes;
    if (source == null) return;

    final outputPixels = _sourceWidth * _sourceHeight * _scale * _scale;
    if (_sourceWidth * _sourceHeight > 8 * 1000 * 1000) {
      setState(
        () => _message = 'Gambar terlalu besar. Batas sementara: 8 megapiksel.',
      );
      return;
    }
    if (outputPixels > 32 * 1000 * 1000) {
      setState(
        () => _message = 'Hasil terlalu besar. Batas sementara: 32 megapiksel.',
      );
      return;
    }

    setState(() {
      _processing = true;
      _progress = 0;
      _message = null;
    });

    try {
      late final UpscaleResult result;
      if (_mode == UpscaleMode.classic) {
        result = await _runner.run(
          UpscaleRequest(
            bytes: source,
            scale: _scale,
            mode: UpscaleMode.classic,
            preset: _preset,
            noiseReduction: _noiseReduction,
            sharpness: _sharpness,
            contrast: _contrast,
          ),
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress.fraction);
          },
        );
      } else {
        _engineSelector.reset();
        result = await _engineSelector.upscale(
          UpscaleRequest(
            bytes: source,
            scale: _scale,
            mode: _mode,
            preset: _preset,
            isCancelled: () => _engineSelector.isCancelled,
            noiseReduction: _noiseReduction,
            sharpness: _sharpness,
            contrast: _contrast,
          ),
          onProgress: (progress) {
            if (mounted) setState(() => _progress = progress.fraction);
          },
        );
      }
      if (!mounted) return;
      setState(() {
        _resultBytes = result.bytes;
        _resultWidth = result.width;
        _resultHeight = result.height;
        _resultSize = result.bytes.length;
        _activeEngine = result.engineName;
        _processing = false;
        _progress = 1;
      });
    } on ProcessCancelledException {
      if (mounted) {
        setState(() {
          _processing = false;
          _progress = 0;
          _message = 'Pemrosesan dibatalkan.';
        });
      }
    } on UpscaleCancelledException {
      if (mounted) {
        setState(() {
          _processing = false;
          _progress = 0;
          _message = 'Pemrosesan dibatalkan.';
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _processing = false;
          _message = 'Gagal memproses: $error';
        });
      }
    }
  }

  void _cancel() {
    _engineSelector.cancel();
    _runner.cancel();
    if (mounted) {
      setState(() {
        _processing = false;
        _progress = 0;
        _message = 'Pemrosesan dibatalkan.';
      });
    }
  }

  Future<Uint8List?> _encodedResult() async {
    final result = _resultBytes;
    if (result == null) return null;
    final format = _exportFormat;
    final quality = _jpegQuality;
    return Isolate.run(() {
      final image = img.decodeImage(result);
      if (image == null) return null;
      return switch (format) {
        _ExportFormat.png => img.encodePng(image),
        _ExportFormat.jpeg => img.encodeJpg(image, quality: quality),
        _ExportFormat.webp => img.encodeWebP(
          image,
          lossless: false,
          quality: quality,
          method: 3,
        ),
      };
    });
  }

  String get _extension => switch (_exportFormat) {
    _ExportFormat.png => 'png',
    _ExportFormat.jpeg => 'jpg',
    _ExportFormat.webp => 'webp',
  };

  String get _mimeType => switch (_exportFormat) {
    _ExportFormat.png => 'image/png',
    _ExportFormat.jpeg => 'image/jpeg',
    _ExportFormat.webp => 'image/webp',
  };

  Future<void> _save() async {
    final bytes = await _encodedResult();
    if (bytes == null) return;
    try {
      await Gal.putImageBytes(
        bytes,
        name: 'jernih_${DateTime.now().millisecondsSinceEpoch}.$_extension',
        album: 'Jernih',
      );
      if (!mounted) return;
      setState(() => _message = 'Hasil berhasil disimpan ke galeri.');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Disimpan sebagai ${_extension.toUpperCase()}')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Gagal menyimpan: $error');
    }
  }

  Future<void> _share() async {
    final bytes = await _encodedResult();
    if (bytes == null) return;
    final name = 'jernih_${DateTime.now().millisecondsSinceEpoch}.$_extension';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, name: name, mimeType: _mimeType)],
          fileNameOverrides: [name],
          title: 'Bagikan hasil Jernih',
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Gagal membagikan hasil: $error');
    }
  }

  Future<void> _compareOcr() async {
    final source = _sourceBytes;
    final result = _resultBytes;
    if (source == null || result == null) return;

    setState(() {
      _ocrRunning = true;
      _ocrSummary = null;
    });

    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    final tempDir = await getTemporaryDirectory();
    final sourceFile = File('${tempDir.path}/jernih_ocr_source.png');
    final resultFile = File('${tempDir.path}/jernih_ocr_result.png');

    try {
      await sourceFile.writeAsBytes(source, flush: true);
      await resultFile.writeAsBytes(result, flush: true);

      final sourceText = await recognizer.processImage(
        InputImage.fromFile(sourceFile),
      );
      final resultText = await recognizer.processImage(
        InputImage.fromFile(resultFile),
      );

      final sourceWords = _ocrWords(sourceText.text);
      final resultWords = _ocrWords(resultText.text);
      final changed = resultWords
          .where((word) => !sourceWords.contains(word))
          .take(12)
          .toSet()
          .toList();

      if (!mounted) return;
      setState(() {
        _ocrRunning = false;
        _ocrSummary = changed.isEmpty
            ? 'OCR lokal: teks tidak menunjukkan kata baru yang berbeda.'
            : 'OCR lokal menemukan kata berbeda: ${changed.join(', ')}';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _ocrRunning = false;
        _ocrSummary = 'OCR tidak dapat dijalankan: $error';
      });
    } finally {
      await recognizer.close();
      if (await sourceFile.exists()) await sourceFile.delete();
      if (await resultFile.exists()) await resultFile.delete();
    }
  }

  Set<String> _ocrWords(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toSet();
  }

  void _rotateSource(int degrees) {
    final current = _sourceBytes;
    if (current == null) return;
    final image = img.decodeImage(current);
    if (image == null) return;
    final rotated = img.copyRotate(image, angle: degrees);
    final bytes = img.encodePng(rotated);
    setState(() {
      _sourceBytes = bytes;
      _sourceWidth = rotated.width;
      _sourceHeight = rotated.height;
      _sourceSize = bytes.length;
    });
  }

  String _formatSize(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Widget _buildEnhancementSlider({
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
    double min = 0,
  }) {
    final max = min == 0 ? 100.0 : 50.0;
    return Row(
      children: [
        SizedBox(width: 108, child: Text(label)),
        Expanded(
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: max.round() ~/ 5,
            label: '${value.round()}',
            onChanged: onChanged,
          ),
        ),
        SizedBox(width: 44, child: Text('${value.round()}')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_processing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || !_processing) return;
        final cancel = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Batalkan pemrosesan?'),
            content: const Text('Gambar asli tetap tersimpan di layar ini.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Lanjutkan'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Batalkan'),
              ),
            ],
          ),
        );
        if (cancel == true) _cancel();
      },
      child: _sourceBytes == null
          ? _buildEmpty(context)
          : _processing
          ? _buildProcessing(context)
          : _resultBytes != null
          ? _buildResult(context)
          : _buildReady(context),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jernih')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.auto_fix_high_outlined,
                    size: 56,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Siapkan gambar untuk diperjelas',
                    style: Theme.of(context).textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'JPG, PNG, dan WebP diproses sepenuhnya di perangkat.',
                    textAlign: TextAlign.center,
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      style: TextTheme.of(context).bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (_loadingImage) ...[
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(),
                    const SizedBox(height: 12),
                    const Text('Membaca gambar...'),
                  ] else ...[
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Pilih dari galeri'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Ambil foto'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReady(BuildContext context) {
    final outputWidth = _sourceWidth * _scale;
    final outputHeight = _sourceHeight * _scale;
    return Scaffold(
      appBar: AppBar(title: const Text('Jernih')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            AspectRatio(
              aspectRatio: _sourceWidth / _sourceHeight,
              child: Image.memory(_sourceBytes!, fit: BoxFit.contain),
            ),
            const SizedBox(height: 12),
            Text(
              '$_sourceWidth × $_sourceHeight px → $outputWidth × $outputHeight px',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text('Ukuran asli ${_formatSize(_sourceSize)}'),
            if (_preset == UpscalePreset.document)
              Row(
                children: [
                  IconButton(
                    tooltip: 'Putar 90° ke kiri',
                    onPressed: () => _rotateSource(270),
                    icon: const Icon(Icons.rotate_left),
                  ),
                  IconButton(
                    tooltip: 'Putar 90° ke kanan',
                    onPressed: () => _rotateSource(90),
                    icon: const Icon(Icons.rotate_right),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            SegmentedButton<UpscalePreset>(
              segments: const [
                ButtonSegment(value: UpscalePreset.photo, label: Text('Foto')),
                ButtonSegment(
                  value: UpscalePreset.document,
                  label: Text('Dokumen'),
                ),
                ButtonSegment(
                  value: UpscalePreset.illustration,
                  label: Text('Ilustrasi'),
                ),
              ],
              selected: {_preset},
              onSelectionChanged: (values) => setState(() {
                _preset = values.first;
                if (_preset == UpscalePreset.document) {
                  _noiseReduction = 35;
                  _sharpness = 65;
                  _contrast = 15;
                } else if (_preset == UpscalePreset.illustration) {
                  _noiseReduction = 10;
                  _sharpness = 45;
                  _contrast = 5;
                } else {
                  _noiseReduction = 15;
                  _sharpness = 35;
                  _contrast = 5;
                }
              }),
            ),
            const SizedBox(height: 12),
            SegmentedButton<UpscaleMode>(
              segments: const [
                ButtonSegment(
                  value: UpscaleMode.classic,
                  label: Text('Klasik'),
                ),
                ButtonSegment(
                  value: UpscaleMode.quality,
                  label: Text('Kualitas ONNX'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (values) =>
                  setState(() => _mode = values.first),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 2, label: Text('2×')),
                ButtonSegment(value: 4, label: Text('4×')),
              ],
              selected: {_scale},
              onSelectionChanged: (values) =>
                  setState(() => _scale = values.first),
            ),
            if (_imageAnalysis != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.analytics_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Analisis lokal: '
                          '${_imageAnalysis!.isLikelyBlurry ? 'kemungkinan buram' : 'detail tampak cukup jelas'}'
                          ' · saran ${_imageAnalysis!.suggestedPreset}, '
                          '${_imageAnalysis!.suggestedScale}×',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Peningkatan kualitas',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            _buildEnhancementSlider(
              label: 'Kurangi noise',
              value: _noiseReduction,
              onChanged: (value) => setState(() => _noiseReduction = value),
            ),
            _buildEnhancementSlider(
              label: 'Ketajaman',
              value: _sharpness,
              onChanged: (value) => setState(() => _sharpness = value),
            ),
            _buildEnhancementSlider(
              label: 'Kontras',
              value: _contrast,
              min: -50,
              onChanged: (value) => setState(() => _contrast = value),
            ),
            if (_preset == UpscalePreset.document) ...[
              const SizedBox(height: 12),
              const Text(
                'Teks kecil, nomor, dan tanda tangan bisa salah ditebak. Periksa dengan dokumen asli.',
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _process,
              icon: const Icon(Icons.auto_fix_high_outlined),
              label: const Text('Perjelas gambar'),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _sourceBytes = null;
                _compareZoomed = false;
                _message = null;
              }),
              icon: const Icon(Icons.close),
              label: const Text('Gambar baru'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessing(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Memproses')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    value: _progress > 0 ? _progress : null,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '${(_progress * 100).round()}%',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _mode == UpscaleMode.quality
                        ? 'Real-ESRGAN ONNX sedang memproses.'
                        : 'Mesin cadangan klasik sedang memproses.',
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: _cancel,
                    icon: const Icon(Icons.stop_outlined),
                    label: const Text('Batal'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hasil')),
      body: SafeArea(
        child: ListView(
          physics: _compareZoomed ? const NeverScrollableScrollPhysics() : null,
          padding: const EdgeInsets.all(16),
          children: [
            CompareSlider(
              before: _sourceBytes!,
              after: _resultBytes!,
              aspectRatio: _resultWidth / _resultHeight,
              beforeWidth: _sourceWidth,
              beforeHeight: _sourceHeight,
              afterWidth: _resultWidth,
              afterHeight: _resultHeight,
              onZoomChanged: (zoomed) {
                if (_compareZoomed != zoomed) {
                  setState(() => _compareZoomed = zoomed);
                }
              },
            ),
            Text(
              'Asli $_sourceWidth × $_sourceHeight px · ${_formatSize(_sourceSize)}',
              textAlign: TextAlign.center,
            ),
            Text(
              'Hasil $_resultWidth × $_resultHeight px · ${_formatSize(_resultSize)}',
              textAlign: TextAlign.center,
            ),
            Text('Mesin: $_activeEngine', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _ocrRunning ? null : _compareOcr,
              icon: _ocrRunning
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.text_fields_outlined),
              label: Text(
                _ocrRunning ? 'Memeriksa teks...' : 'Bandingkan teks OCR',
              ),
            ),
            if (_ocrSummary != null) ...[
              const SizedBox(height: 8),
              Text(
                _ocrSummary!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            SegmentedButton<_ExportFormat>(
              segments: const [
                ButtonSegment(value: _ExportFormat.png, label: Text('PNG')),
                ButtonSegment(value: _ExportFormat.jpeg, label: Text('JPG')),
                ButtonSegment(value: _ExportFormat.webp, label: Text('WebP')),
              ],
              selected: {_exportFormat},
              onSelectionChanged: (values) =>
                  setState(() => _exportFormat = values.first),
            ),
            if (_exportFormat != _ExportFormat.png)
              Row(
                children: [
                  const Text('Kualitas'),
                  Expanded(
                    child: Slider(
                      value: _jpegQuality.toDouble(),
                      min: 50,
                      max: 100,
                      divisions: 10,
                      label: '$_jpegQuality%',
                      onChanged: (value) =>
                          setState(() => _jpegQuality = value.round()),
                    ),
                  ),
                  Text('$_jpegQuality%'),
                ],
              ),
            const SizedBox(height: 12),
            if (_message != null)
              Text(_message!, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: Text('Simpan ${_extension.toUpperCase()} ke galeri'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _share,
              icon: const Icon(Icons.share_outlined),
              label: const Text('Bagikan'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _resultBytes = null;
                _compareZoomed = false;
              }),
              icon: const Icon(Icons.tune_outlined),
              label: const Text('Proses ulang'),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _sourceBytes = null;
                _resultBytes = null;
                _compareZoomed = false;
                _message = null;
              }),
              icon: const Icon(Icons.close),
              label: const Text('Gambar baru'),
            ),
          ],
        ),
      ),
    );
  }
}
