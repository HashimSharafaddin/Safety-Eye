import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../config/colors.dart';
import '../../../config/strings.dart';
import '../../../services/posture.dart';
import '../../../utils/common_themes.dart';


class PostureAlertDialog extends StatelessWidget {
  final PostureResult result;

  const PostureAlertDialog({super.key, required this.result});

  bool get _isFallen => result.posture == HumanPosture.fallen;

  @override
  Widget build(BuildContext context) {
    final accentColor = _isFallen ? alertRed : safetyOrange;
    final bgGradient = _isFallen
        ? [const Color(0xFF1A0000), const Color(0xFF2D0B0B)]
        : [const Color(0xFF1A0D00), const Color(0xFF2D1A0B)];

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: bgGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: accentColor.withOpacity(0.4), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: accentColor.withOpacity(0.25),
              blurRadius: 32,
              spreadRadius: 4,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Header banner ──────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.15),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  // Pulsing icon container
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: accentColor, width: 2),
                    ),
                    child: Icon(
                      _isFallen ? Icons.personal_injury_rounded : Icons.waving_hand_rounded,
                      color: accentColor,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Danger label badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: accentColor.withOpacity(0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.warning_amber_rounded,
                            color: accentColor, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          Strings.postureDialogTitle.tr(),
                          style: cairoBold.copyWith(
                            color: accentColor,
                            fontSize: 13,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Body ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                (_isFallen
                        ? Strings.postureDialogFallen
                        : Strings.postureDialogWaving)
                    .tr(),
                textAlign: TextAlign.center,
                style: cairoMedium.copyWith(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ),

            // ── Confidence chip ────────────────────────────────────────────
            if (result.confidence > 0.0)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Chip(
                  backgroundColor: Colors.white.withOpacity(0.06),
                  side: const BorderSide(color: Colors.white24),
                  avatar: const Icon(Icons.analytics_outlined,
                      size: 16, color: Colors.white54),
                  label: Text(
                    '${Strings.confidence.tr()}: ${(result.confidence * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11),
                  ),
                ),
              ),

            // ── Divider ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Divider(color: Colors.white12, height: 28),
            ),

            // ── Actions ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                children: [
                  // Continue scanning button
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(Icons.videocam_rounded, size: 18),
                      label: Text(Strings.continueScanning.tr()),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: cairoBold.copyWith(fontSize: 14),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // End scan button (primary / danger)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(true),
                      icon: const Icon(Icons.stop_circle_rounded, size: 18),
                      label: Text(Strings.endScan.tr()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: cairoBold.copyWith(fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
