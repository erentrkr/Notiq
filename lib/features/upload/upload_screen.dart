import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_widgets.dart';
import '../../models/document_model.dart';
import '../../models/knowledge_map_model.dart';
import '../../providers/providers.dart';

/// İçerik yükleme: PDF / görsel seç → Gemini dosyayı doğrudan okur (multimodal)
/// ve bilgi haritası oluşturur. Metin girişi yalnızca isteğe bağlı bir
/// alternatiftir; dosya yüklendiğinde metin yazmaya gerek yoktur.
class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _title = TextEditingController();
  final _noteText = TextEditingController();

  DocType _type = DocType.note;
  Uint8List? _fileBytes;
  String? _mimeType;
  String? _pickedFileName;
  bool _analyzing = false;

  @override
  void dispose() {
    _title.dispose();
    _noteText.dispose();
    super.dispose();
  }

  Future<void> _pickPdf() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      withData: true, // byte içeriğini al (multimodal analiz için)
    );
    final file = (res != null && res.files.isNotEmpty) ? res.files.first : null;
    if (file?.bytes != null) {
      setState(() {
        _type = DocType.pdf;
        _fileBytes = file!.bytes;
        _mimeType = 'application/pdf';
        _pickedFileName = file.name;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final img = await ImagePicker().pickImage(source: source, imageQuality: 85);
    if (img == null) return;
    final bytes = await img.readAsBytes();
    setState(() {
      _type = DocType.image;
      _fileBytes = bytes;
      _mimeType = img.mimeType ??
          (img.name.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg');
      _pickedFileName = img.name;
    });
  }

  void _clearFile() {
    setState(() {
      _fileBytes = null;
      _mimeType = null;
      _pickedFileName = null;
      _type = DocType.note;
    });
  }

  bool get _hasFile => _fileBytes != null;

  bool get _canAnalyze =>
      _hasFile || _noteText.text.trim().length > 10;

  String? _extractTextFromPdf(Uint8List bytes) {
    try {
      final document = PdfDocument(inputBytes: bytes);
      final text = PdfTextExtractor(document).extractText();
      document.dispose();
      return text;
    } catch (e) {
      debugPrint('PDF metin çıkarma hatası: $e');
      return null;
    }
  }

  Future<void> _analyze() async {
    final repo = ref.read(dataRepositoryProvider);
    final gemini = ref.read(geminiServiceProvider);
    final user = ref.read(currentUserProvider);
    final userTitle = _title.text.trim();

    setState(() => _analyzing = true);

    final doc = repo.addDocument(
      userId: user?.id ?? 'demo',
      title: userTitle.isEmpty ? 'Analiz ediliyor…' : userTitle,
      type: _type,
    );
    repo.updateDocument(doc.copyWith(status: AnalysisStatus.analyzing));

    try {
      late KnowledgeMap map;
      String extracted;
      var finalTitle = userTitle;

      if (_hasFile) {
        String? pdfText;
        if (_mimeType == 'application/pdf') {
          pdfText = _extractTextFromPdf(_fileBytes!);
        }

        if (pdfText != null && pdfText.trim().length > 20) {
          debugPrint('PDF metni yerel olarak ayıklandı. Karakter sayısı: ${pdfText.length}');
          final contentForGemini = '$pdfText\n\n'
              '${_noteText.text.trim().isEmpty ? '' : 'EK ÖĞRENCİ BAĞLAMI: "${_noteText.text.trim()}"'}';
          map = await gemini.analyzeContent(
            documentId: doc.id,
            content: contentForGemini,
          );
          extracted = pdfText;
          if (finalTitle.isEmpty) finalTitle = map.subject;
        } else {
          debugPrint('Multimodal görsel/taranmış PDF analizi başlatılıyor.');
          final r = await gemini.analyzeMedia(
            documentId: doc.id,
            bytes: _fileBytes!,
            mimeType: _mimeType!,
            extraContext: _noteText.text.trim(),
          );
          map = r.map;
          extracted = r.extractedText;
          if (finalTitle.isEmpty) finalTitle = r.suggestedTitle;
        }
      } else {
        map = await gemini.analyzeContent(
          documentId: doc.id,
          content: _noteText.text.trim(),
        );
        extracted = _noteText.text.trim();
        if (finalTitle.isEmpty) finalTitle = map.subject;
      }

      repo.saveKnowledgeMap(map);
      repo.updateDocument(doc.copyWith(
        title: finalTitle.isEmpty ? 'Adsız içerik' : finalTitle,
        extractedText: extracted,
        status: AnalysisStatus.completed,
      ));
      if (mounted) context.pushReplacement('/document/${doc.id}');
    } catch (e) {
      debugPrint('Analiz hatası: $e');
      repo.updateDocument(doc.copyWith(status: AnalysisStatus.failed));
      if (mounted) {
        setState(() => _analyzing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            content: Text(
              'Analiz başarısız oldu. İnternet bağlantını kontrol edip tekrar dene. '
              'PDF taranmış/görsel tabanlıysa, ilgili sayfanın fotoğrafını '
              'Galeri veya Kamera ile yüklemeyi de deneyebilirsin.\n\nAyrıntı: $e',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_analyzing) {
      return const Scaffold(
        body: LoadingView(
          message:
              'Yapay zeka belgeni okuyor ve analiz ediyor...\nBilgi haritası oluşturuluyor.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('İçerik Yükle')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const Text(
              'Dosya Yükle',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 4),
            const Text(
              'PDF veya fotoğraf seç; yapay zeka içeriğini kendisi okur.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _SourceButton(
                    icon: Icons.picture_as_pdf_outlined,
                    label: 'PDF',
                    selected: _type == DocType.pdf && _hasFile,
                    onTap: _pickPdf,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceButton(
                    icon: Icons.photo_library_outlined,
                    label: 'Galeri',
                    selected: false,
                    onTap: () => _pickImage(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceButton(
                    icon: Icons.photo_camera_outlined,
                    label: 'Kamera',
                    selected: false,
                    onTap: () => _pickImage(ImageSource.camera),
                  ),
                ),
              ],
            ),
            if (_hasFile) ...[
              const SizedBox(height: 12),
              AppCard(
                color: AppColors.successSoft,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pickedFileName ?? 'Dosya seçildi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${(_fileBytes!.lengthInBytes / 1024).round()} KB • analize hazır',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: _clearFile,
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),
            const Text(
              'Başlık (isteğe bağlı)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _title,
              decoration: const InputDecoration(
                hintText: 'Boş bırakırsan yapay zeka otomatik üretir',
              ),
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _hasFile
                        ? 'Ek Not (isteğe bağlı)'
                        : 'Ders Notu Metni',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                if (!_hasFile)
                  const Text(
                    'veya dosya yükle',
                    style: TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteText,
              maxLines: 6,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: _hasFile
                    ? 'Analize yön vermek istersen bir not ekleyebilirsin '
                        '(örn. "2. üniteye odaklan").'
                    : 'Dosya yüklemek yerine notunu buraya yapıştırabilirsin.',
              ),
            ),

            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: _canAnalyze ? _analyze : null,
              icon: const Icon(Icons.auto_awesome, size: 20),
              label: const Text('Analiz Et ve Bilgi Haritası Oluştur'),
            ),
            const SizedBox(height: 10),
            const Center(
              child: Text(
                'PDF ve görseller Gemini tarafından doğrudan okunur.',
                style: TextStyle(color: AppColors.textTertiary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SourceButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
