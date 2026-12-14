import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/theme/app_theme.dart';
import 'quiz_data.dart';

Future<bool?> showQuizPopup({
  required BuildContext context,
  required QuizQuestion question,
  required int currentQuestion,
  required int totalQuestions,
}) {
  return showDialog<bool?>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => _QuizPopupDialog(
      question: question,
      currentQuestion: currentQuestion,
      totalQuestions: totalQuestions,
    ),
  );
}

class _QuizPopupDialog extends StatefulWidget {
  const _QuizPopupDialog({
    required this.question,
    required this.currentQuestion,
    required this.totalQuestions,
  });

  final QuizQuestion question;
  final int currentQuestion;
  final int totalQuestions;

  @override
  State<_QuizPopupDialog> createState() => _QuizPopupDialogState();
}

class _QuizPopupDialogState extends State<_QuizPopupDialog> {
  int? _selectedIndex;
  bool _submitted = false;
  Timer? _autoCloseTimer;

  static const List<String> _labels = ['A', 'B', 'C', 'D'];

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    super.dispose();
  }

  void _submitAnswer() {
    if (_selectedIndex == null || _submitted) return;
    final isCorrect = _selectedIndex == widget.question.correctAnswerIndex;
    setState(() {
      _submitted = true;
    });

    _autoCloseTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        Navigator.of(context).pop(isCorrect);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeTotal = widget.totalQuestions <= 0 ? 1 : widget.totalQuestions;
    final safeCurrent = widget.currentQuestion.clamp(1, safeTotal);
    final progress = safeCurrent / safeTotal;

    return Dialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cornerBlob,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Kuis Wirausaha',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Soal $safeCurrent / $safeTotal',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: AppColors.inputFill,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.question.question,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              ...List.generate(widget.question.choices.length, (index) {
                final isSelected = _selectedIndex == index;
                final isCorrectChoice =
                    index == widget.question.correctAnswerIndex;

                Color bgColor = AppColors.surface;
                Color borderColor = AppColors.border;
                Color badgeColor = AppColors.inputFill;

                if (_submitted) {
                  if (isCorrectChoice) {
                    bgColor = const Color(0xFFEAF7EE);
                    borderColor = AppColors.success;
                    badgeColor = AppColors.success;
                  } else if (isSelected) {
                    bgColor = const Color(0xFFFDECEC);
                    borderColor = AppColors.accent;
                    badgeColor = AppColors.accent;
                  }
                } else if (isSelected) {
                  bgColor = AppColors.cornerBlob;
                  borderColor = AppColors.primaryDark;
                  badgeColor = AppColors.primary;
                }

                final label = index < _labels.length ? _labels[index] : '?';
                final badgeTextColor =
                    _submitted && (isCorrectChoice || isSelected)
                        ? Colors.white
                        : AppColors.ink;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: _submitted
                          ? null
                          : () => setState(() => _selectedIndex = index),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor, width: 1.4),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                label,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: badgeTextColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.question.choices[index],
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
              if (_submitted) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.question.explanation,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _submitted
                          ? null
                          : () => Navigator.of(context).pop(null),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        foregroundColor: AppColors.inkMuted,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Lewati'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed:
                          (_selectedIndex == null || _submitted) ? null : _submitAnswer,
                      child: const Text('Jawab'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
