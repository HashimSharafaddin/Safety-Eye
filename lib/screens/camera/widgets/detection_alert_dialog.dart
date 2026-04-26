import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../config/colors.dart';
import '../../../config/strings.dart';
import '../../../utils/common_themes.dart';

/// A premium custom dialog shown for general detections (fire, smoke, human).
class DetectionAlertDialog extends StatelessWidget {
  final List<String> detectedLabels;
  final String primaryIndex;

  const DetectionAlertDialog({
    super.key,
    required this.detectedLabels,
    required this.primaryIndex,
  });

  bool get _isDanger => primaryIndex == '1' || primaryIndex == '2'; // fire or smoke

  String _translateLabels() {
    const Map<String, String> keyMap = {
      'human': Strings.human,
      'fire': Strings.fire,
      'smoke': Strings.smoke,
    };
    // Get the current locale language
    // But since context is not available here, we'll map and translate using tr()
    final translated = detectedLabels
        .map((s) => s.trim().toLowerCase())
        .map((s) => keyMap.containsKey(s) ? keyMap[s]!.tr() : s)
        .toList();
    return translated.join('، ');
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = _isDanger ? alertRed : Colors.blueAccent;
    final bgGradient = _isDanger
        ? [const Color(0xFF1A0000), const Color(0xFF2D0B0B)]
        : [const Color(0xFF000A1A), const Color(0xFF0B1A2D)];

    final title = _isDanger ? 'fire_dialog_title'.tr() : 'tts_human'.tr();
    final bodyText = _isDanger ? 'fire_dialog_body'.tr() : 'home_labels'.tr(namedArgs: {'labels': _translateLabels()});
    final iconData = primaryIndex == '1' 
        ? Icons.local_fire_department_rounded 
        : primaryIndex == '2' 
            ? Icons.cloud_rounded 
            : Icons.person_rounded;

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
                      iconData,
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
                        Icon(_isDanger ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                            color: accentColor, size: 16),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: cairoBold.copyWith(
                              color: accentColor,
                              fontSize: 13,
                              letterSpacing: 0.5,
                            ),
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
                bodyText,
                textAlign: TextAlign.center,
                style: cairoMedium.copyWith(
                  color: Colors.white.withOpacity(0.85),
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ),
            
            // Detected elements chip
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Chip(
                backgroundColor: Colors.white.withOpacity(0.06),
                side: const BorderSide(color: Colors.white24),
                avatar: const Icon(Icons.radar_rounded,
                    size: 16, color: Colors.white54),
                label: Text(
                  _translateLabels(),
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
