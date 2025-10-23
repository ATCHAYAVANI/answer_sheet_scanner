// lib/scanning_module/scanning_page.dart
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:open_filex/open_filex.dart';
import 'package:permission_handler/permission_handler.dart';

class ScanningPage extends StatefulWidget {
  const ScanningPage({Key? key}) : super(key: key);

  @override
  State<ScanningPage> createState() => _ScanningPageState();
}

class _ScanningPageState extends State<ScanningPage> {
  CameraController? _controller;
  bool _isCameraReady = false;
  final List<Uint8List> _capturedImagesBytes = [];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  // ------------------ CAMERA INITIALIZATION ------------------
  Future<void> _initCamera() async {
    await Permission.camera.request();

    if (!await Permission.camera.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera permission denied')),
      );
      return;
    }

    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No camera found')),
      );
      return;
    }

    _controller = CameraController(cameras[0], ResolutionPreset.high);
    await _controller!.initialize();

    if (mounted) setState(() => _isCameraReady = true);
  }

  // ------------------ CAPTURE IMAGE ------------------
  Future<void> _captureImage() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    final XFile xfile = await _controller!.takePicture();
    final bytes = await xfile.readAsBytes();

    setState(() {
      _capturedImagesBytes.add(bytes);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('📸 Captured image #${_capturedImagesBytes.length}')),
    );
  }

  // ------------------ CREATE AND OPEN PDF ------------------
  Future<void> _createPdf() async {
    if (_capturedImagesBytes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No images captured')),
      );
      return;
    }

    // Request storage permission
    var status = await Permission.manageExternalStorage.request();
    if (!status.isGranted) {
      status = await Permission.storage.request();
    }

    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage permission denied')),
      );
      return;
    }

    final pdf = pw.Document();

    for (final bytes in _capturedImagesBytes) {
      final image = pw.MemoryImage(bytes);
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) => pw.Center(
            child: pw.Image(image, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }

    final pdfBytes = await pdf.save();

    // ✅ Save to public Downloads folder
    final downloadsDir = Directory('/storage/emulated/0/Download');
    if (!await downloadsDir.exists()) {
      await downloadsDir.create(recursive: true);
    }

    final pdfFile = File(
      '${downloadsDir.path}/AnswerSheet_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );

    await pdfFile.writeAsBytes(pdfBytes);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('✅ PDF saved to: ${pdfFile.path}')),
    );

    // ✅ Open the generated PDF automatically
    await OpenFilex.open(pdfFile.path);
  }

  // ------------------ THUMBNAIL PREVIEW ------------------
  Widget _thumbnails() {
    if (_capturedImagesBytes.isEmpty) {
      return const Text('No images captured');
    }
    return SizedBox(
      height: 140,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _capturedImagesBytes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          return Image.memory(
            _capturedImagesBytes[i],
            width: 100,
            height: 140,
            fit: BoxFit.cover,
          );
        },
      ),
    );
  }

  // ------------------ UI BUILD ------------------
  @override
  Widget build(BuildContext context) {
    if (!_isCameraReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Answer Sheets')),
      body: Stack(
        children: [
          CameraPreview(_controller!),
          Positioned(
            bottom: 100,
            left: 0,
            right: 0,
            child: Center(child: _thumbnails()),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'captureBtn',
            onPressed: _captureImage,
            child: const Icon(Icons.camera_alt),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'pdfBtn',
            onPressed: _createPdf,
            backgroundColor: Colors.green,
            child: const Icon(Icons.picture_as_pdf),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
