import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class UploadPrescriptionScreen extends StatefulWidget {
  const UploadPrescriptionScreen({super.key});

  @override
  State<UploadPrescriptionScreen> createState() =>
      _UploadPrescriptionScreenState();
}

class _UploadPrescriptionScreenState extends State<UploadPrescriptionScreen> {
  final _notes = TextEditingController();
  XFile? _image;
  bool _submitting = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('رفع الوصفة الطبية')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.iceDeep),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_user_rounded,
                    color: AppColors.primary, size: 26),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('مراجعة صيدلانية قبل الطلب',
                          style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark)),
                      SizedBox(height: 2),
                      Text(
                        'ارفع صورة واضحة للوصفة وسيراجعها صيدلاني مختص قبل صرف الأدوية.',
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.55,
                            color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'صورة الوصفة'),
          if (_image != null)
            _AttachedCard(
              fileName: _image!.name,
              onRemove: () => setState(() => _image = null),
            )
          else
            InkWell(
              onTap: _pickSource,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 190,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.iceDeep),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                        color: AppColors.ice,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.upload_file_rounded,
                          color: AppColors.primary, size: 30),
                    ),
                    const SizedBox(height: 12),
                    const Text('اضغط لرفع صورة الوصفة',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(height: 3),
                    const Text('JPG أو PNG • بحد أقصى 10 ميجابايت',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.grayLight)),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _pickSource,
                      icon: const Icon(Icons.add_photo_alternate_outlined,
                          size: 17),
                      label: const Text('اختيار صورة'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16),
                        textStyle: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'ملاحظات إضافية'),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'مثال: أرجو صرف البديل الأرخص إن توفر...',
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('نصائح لصورة واضحة',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                SizedBox(height: 8),
                _Tip(text: 'أظهر الوصفة كاملة داخل الإطار'),
                _Tip(text: 'تأكد من وضوح اسم الطبيب والأدوية'),
                _Tip(text: 'التقط الصورة في إضاءة جيدة'),
              ],
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'إرسال الوصفة للمراجعة',
            icon: Icons.send_rounded,
            loading: _submitting,
            onPressed: _submit,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () {},
              child: const Text('لديك وصفة ورقية؟ يمكنك إحضارها للصيدلية',
                  style: TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight)),
            ),
          ),
        ],
      ),
    );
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
      setState(() => _image = picked);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الكاميرا أو المعرض، حاول مرة أخرى')),
      );
    }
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
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_image == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى إرفاق صورة الوصفة أولاً')),
      );
      return;
    }
    final state = context.read<AppState>();
    setState(() => _submitting = true);
    try {
      final bytes = await _image!.readAsBytes();
      final id = await state.submitPrescription(
        notes: _notes.text.trim(),
        imageBytes: bytes,
        fileName: _image!.name,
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

class _AttachedCard extends StatelessWidget {
  final String fileName;
  final VoidCallback onRemove;

  const _AttachedCard({required this.fileName, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: const BorderSide(color: AppColors.success),
      color: AppColors.successSoft,
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.description_rounded,
                color: AppColors.success, size: 28),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fileName,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
                const SizedBox(height: 2),
                const Text('تم الإرفاق • جاهزة للمراجعة',
                    style: TextStyle(
                        fontSize: 10.5, color: AppColors.success)),
                const SizedBox(height: 4),
                const Pill(
                    text: 'بانتظار إرسالها',
                    color: AppColors.success,
                    background: Colors.white),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.danger, size: 20),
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
