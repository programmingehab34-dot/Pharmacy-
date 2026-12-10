import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';

const int _maxPrescriptionBytes = 10 * 1024 * 1024;

String _fileSizeLabel(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} ميجابايت';
  }
  return '${(bytes / 1024).toStringAsFixed(0)} كيلوبايت';
}

class UploadPrescriptionScreen extends StatefulWidget {
  const UploadPrescriptionScreen({super.key});

  @override
  State<UploadPrescriptionScreen> createState() =>
      _UploadPrescriptionScreenState();
}

class _UploadPrescriptionScreenState extends State<UploadPrescriptionScreen> {
  final _notes = TextEditingController();
  XFile? _image;
  Uint8List? _imageBytes;
  bool _submitting = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _image != null && _imageBytes != null;

    return Scaffold(
      appBar: AppBar(title: const Text('رفع الوصفة الطبية')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          const _PrescriptionHero(),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(child: SectionHeader(title: 'صورة الوصفة')),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.coralSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'مطلوب',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.coralText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (hasImage)
            _PrescriptionPreviewCard(
              fileName: _image!.name,
              bytes: _imageBytes!,
              onPreview: _showPreview,
              onReplace: _pickSource,
              onRemove: _clearImage,
            )
          else
            _UploadDropzone(onTap: _pickSource),
          const SizedBox(height: 10),
          const Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 14, color: AppColors.success),
              SizedBox(width: 5),
              Expanded(
                child: Text(
                  'تُحفظ صورة الوصفة في مساحة خاصة ولا يراها إلا الصيدلاني المختص.',
                  style: TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'ملاحظات إضافية'),
          TextField(
            controller: _notes,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(
              hintText: 'مثال: أرجو صرف البديل الأرخص إن توفر...',
            ),
          ),
          const SizedBox(height: 6),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Row(
                  children: [
                    Icon(Icons.lightbulb_outline_rounded,
                        size: 18, color: AppColors.gold),
                    SizedBox(width: 6),
                    Text('نصائح لصورة واضحة',
                        style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                  ],
                ),
                SizedBox(height: 9),
                _Tip(text: 'أظهر الوصفة كاملة داخل الإطار'),
                _Tip(text: 'تأكد من وضوح اسم الطبيب والأدوية'),
                _Tip(text: 'التقط الصورة في إضاءة جيدة وبدون انعكاس'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'إرسال الوصفة للمراجعة',
            icon: Icons.send_rounded,
            loading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_user_outlined,
                  size: 13, color: AppColors.grayLight),
              SizedBox(width: 5),
              Flexible(
                child: Text(
                  'يراجع الوصفة صيدلاني مرخّص قبل صرف أي دواء.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _clearImage() {
    setState(() {
      _image = null;
      _imageBytes = null;
    });
  }

  Future<void> _pickSource() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('إرفاق الوصفة',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('اختر طريقة إرفاق صورة الوصفة',
                style: TextStyle(fontSize: 11.5, color: AppColors.gray)),
            const SizedBox(height: 14),
            _sourceTile(
              icon: Icons.photo_camera_outlined,
              title: 'التقاط صورة بالكاميرا',
              subtitle: 'صوّر الوصفة الآن',
              onTap: () => Navigator.of(context).pop('camera'),
            ),
            const SizedBox(height: 8),
            _sourceTile(
              icon: Icons.photo_library_outlined,
              title: 'اختيار من المعرض',
              subtitle: 'اختر صورة محفوظة في هاتفك',
              onTap: () => Navigator.of(context).pop('gallery'),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2000,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > _maxPrescriptionBytes) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حجم الصورة كبير. اختر صورة أصغر من 10 ميجابايت.'),
          ),
        );
        return;
      }
      setState(() {
        _image = picked;
        _imageBytes = bytes;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الكاميرا أو المعرض، حاول مرة أخرى')),
      );
    }
  }

  Future<void> _showPreview() async {
    final bytes = _imageBytes;
    if (bytes == null) return;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(14),
        child: SafeArea(
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.78,
                  ),
                  child: InteractiveViewer(
                    minScale: 1,
                    maxScale: 4,
                    child: Image.memory(bytes, fit: BoxFit.contain),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black.withOpacity(0.55),
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 21),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600)),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.grayLight)),
              ],
            ),
          ),
          const Icon(Icons.arrow_back_ios_new_rounded,
              size: 12, color: AppColors.grayLight),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final image = _image;
    if (image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إرفاق صورة الوصفة أولاً')),
      );
      return;
    }
    final state = context.read<AppState>();
    setState(() => _submitting = true);
    try {
      final bytes = _imageBytes ?? await image.readAsBytes();
      final id = await state.submitPrescription(
        notes: _notes.text.trim(),
        imageBytes: bytes,
        fileName: image.name,
      );
      if (!mounted) return;
      if (id == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.lastError ?? 'تعذر إرسال الوصفة، حاول مرة أخرى'),
          ),
        );
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تم إرسال الوصفة'),
          content: const Text(
            'استلمنا وصفتك الطبية، وسيراجعها صيدلاني مختص. سنبلغك بالنتيجة عبر الإشعارات.',
            style: TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('حسناً'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر قراءة الصورة، حاول مرة أخرى')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _PrescriptionHero extends StatelessWidget {
  const _PrescriptionHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -60,
            left: -38,
            child: GlowOrb(size: 155, opacity: 0.08),
          ),
          Positioned(
            bottom: -65,
            right: -30,
            child: GlowOrb(
              size: 150,
              color: AppColors.gold,
              opacity: 0.13,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.verified_user_rounded,
                        color: Colors.white, size: 23),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'وصفة طبية آمنة',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'مراجعة صيدلانية قبل الصرف',
                          style: TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.14)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_rounded,
                            size: 12, color: AppColors.goldLight),
                        SizedBox(width: 4),
                        Text(
                          'خاص',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                'ارفع صورة واضحة للوصفة، وسيتواصل معك صيدلاني مختص للتأكد من الأدوية والجرعات قبل تجهيز طلبك.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 11.5,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 13),
              const Row(
                children: [
                  Expanded(
                    child: _HeroStep(
                      icon: Icons.upload_file_rounded,
                      label: 'ارفع الصورة',
                    ),
                  ),
                  _HeroDivider(),
                  Expanded(
                    child: _HeroStep(
                      icon: Icons.medical_services_outlined,
                      label: 'مراجعة الصيدلاني',
                    ),
                  ),
                  _HeroDivider(),
                  Expanded(
                    child: _HeroStep(
                      icon: Icons.notifications_active_outlined,
                      label: 'إشعار بالنتيجة',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStep extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroStep({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.14)),
          ),
          child: Icon(icon, size: 16, color: Colors.white),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.72),
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  const _HeroDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Icon(
        Icons.chevron_left_rounded,
        size: 16,
        color: Colors.white.withOpacity(0.25),
      ),
    );
  }
}

class _UploadDropzone extends StatelessWidget {
  final VoidCallback onTap;

  const _UploadDropzone({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.iceDeep, width: 1.3),
          boxShadow: AppShadows.card,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: const BoxDecoration(
                color: AppColors.ice,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_photo_alternate_rounded,
                  color: AppColors.primary, size: 31),
            ),
            const SizedBox(height: 12),
            const Text('ارفع صورة الوصفة',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 3),
            const Text('صوّر الوصفة أو اخترها من معرض هاتفك',
                style: TextStyle(
                    fontSize: 10.5, color: AppColors.grayLight)),
            const SizedBox(height: 11),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.camera_alt_rounded,
                      size: 15, color: Colors.white),
                  SizedBox(width: 5),
                  Text(
                    'اختيار صورة',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            const Text('JPG أو PNG • بحد أقصى 10 ميجابايت',
                style:
                    TextStyle(fontSize: 9.5, color: AppColors.grayLight)),
          ],
        ),
      ),
    );
  }
}

class _PrescriptionPreviewCard extends StatelessWidget {
  final String fileName;
  final Uint8List bytes;
  final VoidCallback onPreview;
  final VoidCallback onReplace;
  final VoidCallback onRemove;

  const _PrescriptionPreviewCard({
    required this.fileName,
    required this.bytes,
    required this.onPreview,
    required this.onReplace,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      border: const BorderSide(color: AppColors.iceDeep),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onPreview,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    bytes,
                    width: 92,
                    height: 104,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  ),
                ),
                Positioned(
                  bottom: 5,
                  left: 5,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.zoom_in_rounded,
                        size: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Pill(
                      text: 'مرفقة',
                      icon: Icons.check_rounded,
                      color: AppColors.successText,
                      background: AppColors.successSoft,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${_fileSizeLabel(bytes.length)} • اضغط على الصورة لمعاينتها',
                  style: const TextStyle(
                      fontSize: 10, color: AppColors.grayLight),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 2,
                  children: [
                    TextButton.icon(
                      onPressed: onReplace,
                      icon: const Icon(Icons.sync_rounded, size: 16),
                      label: const Text('استبدال',
                          style: TextStyle(fontSize: 11)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline_rounded,
                          size: 16, color: AppColors.danger),
                      label: const Text('إزالة',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.danger)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 7),
                        minimumSize: const Size(0, 32),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tip extends StatelessWidget {
  final String text;

  const _Tip({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded,
              size: 15, color: AppColors.success),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.gray)),
          ),
        ],
      ),
    );
  }
}
