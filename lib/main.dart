import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  runApp(const WadiaaGeneratorApp());
}

class WadiaaGeneratorApp extends StatelessWidget {
  const WadiaaGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'وديعة — المولد المشفر',
      theme: ThemeData(
        primaryColor: const Color(0xFF0C3559),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0C3559)),
      ),
      home: const GeneratorScreen(),
    );
  }
}

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _refController = TextEditingController(text: '01');
  final GlobalKey _globalKey = GlobalKey();

  String _qrPayload = '';
  String _displayedRef = '01';
  bool _isGenerated = false;

  static const String _programmaticKey = 'wadiaa_fixed_secret_key_2026';
  static const String _prefix = 'WADIAA_ENC:';

  String _encryptUrl(String rawUrl) {
    final keyBytes = utf8.encode(_programmaticKey);
    final dataBytes = utf8.encode(rawUrl);
    final xoredBytes = List<int>.generate(
      dataBytes.length,
      (i) => dataBytes[i] ^ keyBytes[i % keyBytes.length],
    );
    return '$_prefix${base64Encode(xoredBytes)}';
  }

  void _generateCode() {
    final url = _urlController.text.trim();
    final ref = _refController.text.trim().isEmpty
        ? '01'
        : _refController.text.trim();

    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إدخال رابط Google Drive أولاً')),
      );
      return;
    }

    setState(() {
      _qrPayload = _encryptUrl(url);
      _displayedRef = ref;
      _isGenerated = true;
    });
  }

  Future<void> _saveAndSharePng() async {
    try {
      final boundary =
          _globalKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/wadiaa_qr_$_displayedRef.png');
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'كود وديعة المرجع $_displayedRef',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ أو مشاركة الصورة: $e')),
      );
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _refController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'وديعة — المولد المشفر',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF0C3559),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              TextField(
                controller: _urlController,
                decoration: const InputDecoration(
                  labelText: 'رابط Google Drive',
                  hintText: 'https://drive.google.com/...',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _refController,
                decoration: const InputDecoration(
                  labelText: 'الرقم المرجعي',
                  hintText: 'مثال: 01',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.text,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _generateCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B8A74),
                  minimumSize: const Size.fromHeight(50),
                ),
                child: const Text(
                  'توليد الكود المشفر',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
              const SizedBox(height: 30),
              if (_isGenerated) ...[
                RepaintBoundary(
                  key: _globalKey,
                  child: Container(
                    color: Colors.white,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        QrImageView(
                          data: _qrPayload,
                          version: QrVersions.auto,
                          size: 220.0,
                          backgroundColor: Colors.white,
                          eyeStyle: const QrEyeStyle(
                            eyeShape: QrEyeShape.square,
                            color: Color(0xFF000000),
                          ),
                          dataModuleStyle: const QrDataModuleStyle(
                            dataModuleShape: QrDataModuleShape.square,
                            color: Color(0xFF000000),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _displayedRef,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF000000),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _saveAndSharePng,
                  icon: const Icon(Icons.share, color: Colors.white),
                  label: const Text(
                    'حفظ ومشاركة الصورة',
                    style: TextStyle(color: Colors.white),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF333333),
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
