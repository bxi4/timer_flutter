import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AddTimerDialog extends StatefulWidget {
  final Function(String name, int minutes) onAdd;

  const AddTimerDialog({super.key, required this.onAdd});

  @override
  State<AddTimerDialog> createState() => _AddTimerDialogState();
}

class _AddTimerDialogState extends State<AddTimerDialog> {
  final _nameCtrl = TextEditingController();
  final _minutesCtrl = TextEditingController(text: '1');
  int _selectedMinutes = 1;
  String? _nameError;
  String? _minutesError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _minutesCtrl.dispose();
    super.dispose();
  }

  void _selectMinutes(int m) {
    setState(() {
      _selectedMinutes = m;
      _minutesCtrl.text = m.toString();
      _minutesError = null;
    });
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final minutes = int.tryParse(_minutesCtrl.text.trim());

    setState(() {
      _nameError = name.isEmpty ? 'يرجى إدخال الاسم' : null;
      _minutesError =
          (minutes == null || minutes <= 0) ? 'يرجى إدخال مدة صحيحة' : null;
    });

    if (_nameError != null || _minutesError != null) return;

    widget.onAdd(name, minutes!);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF16162A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C6FFF).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.timer_outlined,
                    color: Color(0xFF7C6FFF),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Text(
                  'مؤقت جديد',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            _buildLabel('الاسم'),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'اسم اللاعب:',
                hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3), fontSize: 14),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.07),
                errorText: _nameError,
                prefixIcon: const Icon(Icons.label_outline,
                    color: Color(0xFF7C6FFF), size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: Color(0xFF7C6FFF), width: 1.5),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            const SizedBox(height: 20),
            _buildLabel('المدة (دقائق)'),
            const SizedBox(height: 8),
            TextField(
              controller: _minutesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: Colors.white, fontSize: 16),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: 'عدد الدقائق',
                hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.3), fontSize: 14),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.07),
                errorText: _minutesError,
                prefixIcon: const Icon(Icons.access_time,
                    color: Color(0xFF7C6FFF), size: 20),
                suffixText: 'دقيقة',
                suffixStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4), fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      const BorderSide(color: Color(0xFF7C6FFF), width: 1.5),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              ),
              onChanged: (v) {
                final val = int.tryParse(v);
                if (val != null && val > 0) {
                  setState(() {
                    _selectedMinutes = val;
                    _minutesError = null;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            _buildLabel('اختيار سريع'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [1, 2, 5, 10, 15, 30, 60].map((m) {
                final isSelected =
                    _selectedMinutes == m && _minutesCtrl.text == m.toString();
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _selectMinutes(m);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(
                              colors: [Color(0xFF7C6FFF), Color(0xFF5A4FD4)],
                            )
                          : null,
                      color: isSelected
                          ? null
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected
                            ? Colors.transparent
                            : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Text(
                      m >= 60 ? '${m ~/ 60} ساعة' : '$m د',
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  _submit();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C6FFF),
                  foregroundColor: Colors.white,
                  elevation: 8,
                  shadowColor: const Color(0xFF7C6FFF).withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_circle_outline, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'إضافة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.5),
        fontSize: 13,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.3,
      ),
    );
  }
}
