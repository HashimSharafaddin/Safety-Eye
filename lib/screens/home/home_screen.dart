import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:safety_eye/screens/home/widgets/animated_ai_scan_icon_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/colors.dart';
import '../../config/strings.dart';
import '../../database/app_database.dart';
import '../../models/detection.dart';
import '../../utils/common_themes.dart';
import '../camera/camera_screen.dart';


class HomeScreen extends StatefulWidget {
  final String userName;

  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {


  void _navigateToCamera() async {
    // 1. Check current camera permission status.
    var status = await Permission.camera.status;

    // 2. Not determined yet — request it.
    if (status.isDenied) {
      status = await Permission.camera.request();
    }

    if (!mounted) return;

    // 3. Permanently denied — guide user to settings.
    if (status.isPermanentlyDenied) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.camera_alt_outlined, color: safetyOrange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Strings.cameraPermissionTitle.tr(),
                  style: cairoBold.copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
          content: Text(Strings.cameraPermissionDenied.tr()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('cancel'.tr(),
                  style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: safetyOrange,
                  foregroundColor: Colors.white),
              onPressed: () {
                Navigator.of(ctx).pop();
                openAppSettings();
              },
              child: Text(Strings.cameraPermissionSettings.tr()),
            ),
          ],
        ),
      );
      return;
    }

    // 4. Denied after explicit request — show rationale dialog.
    if (status.isDenied) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.camera_alt_outlined, color: safetyOrange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  Strings.cameraPermissionTitle.tr(),
                  style: cairoBold.copyWith(fontSize: 16),
                ),
              ),
            ],
          ),
          content: Text(Strings.cameraPermissionBody.tr()),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('cancel'.tr(),
                  style: const TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: safetyOrange,
                  foregroundColor: Colors.white),
              onPressed: () async {
                Navigator.of(ctx).pop();
                // Try requesting again from settings.
                await openAppSettings();
              },
              child: Text(Strings.cameraPermissionGrant.tr()),
            ),
          ],
        ),
      );
      return;
    }

    // 5. Permission granted — open camera.
    if (status.isGranted) {
      final result = await Navigator.push<Detection>(
        context,
        MaterialPageRoute(builder: (context) => const CameraScreen()),
      );
      if (result != null && mounted) setState(() {});
    }
  }

  // Replaced with dialog

  Future<bool> _showExitDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(Strings.exitAppMessage.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(Strings.no.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(Strings.yes.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _confirmAndDelete(BuildContext context, DetectionHistoryEntry row) async {
    final db = context.read<AppDatabase>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(Strings.deleteDetectionTitle.tr()),
        content: Text(Strings.deleteDetectionMessage.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(Strings.cancel.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(Strings.delete.tr(), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await db.deleteDetection(row.id);
      
      if (row.imagePath.isNotEmpty) {
        final file = File(row.imagePath);
        if (await file.exists()) {
          try {
            await file.delete();
          } catch (e) {
            debugPrint('Failed to delete image: $e');
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = context.read<AppDatabase>();
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _showExitDialog(context);
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: colorPrimary,
        body: SafeArea(
        child: StreamBuilder<List<DetectionHistoryEntry>>(
          stream: db.watchHistory(),
          builder: (context, snapshot) {
            final detections = snapshot.data ?? const [];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [


                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [

                          Text('${_getGreeting(widget.userName)}', style: cairoBold.copyWith( color: darkGray, fontSize: 18,)),

                          SizedBox(height: 5,),

                          Text('${widget.userName}',
                              style: cairoMedium.copyWith( color: Colors.black, fontSize: 16,)
                          ),
                        ],
                      ),



                      IconButton(
                        tooltip: Strings.changeLanguage.tr(),
                        onPressed: () => showLanguageChangeDialog(context),
                        icon: const Icon(Icons.language, color: darkGray),
                      ),

                    ],
                  ),
                ),


                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        Strings.homeHistoryTitle.tr(),
                        style: cairoBold.copyWith(fontSize: 18, color: darkGray,),
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: safetyOrange.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          Strings.homeScanCount.tr(namedArgs: {'count': '${detections.length}'}),
                          style: cairoBold.copyWith(fontSize: 12, color: safetyOrange,),
                        ),
                      ),
                    ],
                  ),
                ),


                Expanded(
                  child: detections.isEmpty ?
                  Center(
                    child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.history, size: 80, color: lightGray.withOpacity(0.5)),
                              const SizedBox(height: 16),
                              Text(
                                Strings.homeEmptyHistory.tr(),
                                style: cairoMedium.copyWith(fontSize: 16, color: lightGray),
                              ),
                            ],
                          ),
                        ) :
                  ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: detections.length,
                    itemBuilder: (context, index) {
                      return _buildDetectionCard(context, detections[index]);
                      },
                  ),
                ),
              ],
            );
          },
        ),
      ),
        floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToCamera,
        backgroundColor: safetyOrange,
        elevation: 4,
        icon:
        AnimatedAiScanIconWidget(
          assetPath: 'assets/images/ic_scanner.svg',
          size: 30,
          colorFilter: ColorFilter.mode(Colors.white, BlendMode.srcIn), // Change color
        ),
        // icon: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
        label: Text(
          'home_start_scan'.tr(),
          style: cairoBold.copyWith(color: Colors.white, fontSize: 16),
        ),
      ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    )
    );
  }

  Widget _buildDetectionCard(BuildContext context, DetectionHistoryEntry row) {
    final locale = context.locale.toString();
    final dateFormat = DateFormat('dd/MM/yyyy - HH:mm', locale);

    final ui = Detection(
      id: row.id.toString(),
      date: row.createdAt,
      hasFireDetected: row.hasFireOrSmoke,
      imagePath: row.imagePath,
      labelsCsv: row.labelsCsv,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 8),
        child: Row(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12),),
              clipBehavior: Clip.antiAlias,
              child: ui.imagePath.isNotEmpty ?
              Image.file(File(ui.imagePath),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.broken_image_outlined,
                  color: Colors.grey[400],
                  size: 40,
                ),
              ) :
              Icon(Icons.image_outlined, color: Colors.grey[400], size: 40,),
            ),

            const SizedBox(width: 8),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [

                      Flexible(
                        child: Text(
                        dateFormat.format(ui.date),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: darkGray,
                        ),
                      )
                      ),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: ui.hasFireOrSmoke ? alertRed.withOpacity(0.1) : successGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ui.hasFireOrSmoke ? 'home_danger'.tr() : 'home_safe'.tr(),
                              style: TextStyle(color: ui.hasFireOrSmoke ? alertRed : successGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              ui.hasFireOrSmoke ? Icons.warning_rounded : Icons.check_circle_rounded,
                              size: 15,
                              color: ui.hasFireOrSmoke ? alertRed : successGreen,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  Text(
                    _descriptionText(ui),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12,
                      color: lightGray,
                    ),
                  ),

                  if (ui.labelsCsv.isNotEmpty && ui.labelsCsv != 'none')
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        'home_labels'.tr(namedArgs: {'labels': _translateLabels(ui.labelsCsv)}),
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 11,
                          color: lightGray,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              padding: EdgeInsets.all(1),
              icon: const Icon(Icons.delete_outline, color: alertRed),
              onPressed: () => _confirmAndDelete(context, row),
            ),
          ],
        ),
      ),
    );
  }



  String _getGreeting(String name){
    final now = DateTime.now();
    final hour = now.hour;
    final weekDay = now.weekday;
    if(weekDay==DateTime.friday){
      return Strings.blessedFriday.tr();
    }

    if(hour >= 6 && hour < 12){
      return Strings.goodMorning;
    }
    else if(hour >= 12 && hour < 17){
      return Strings.haveANiceDay.tr();
    }
    else if(hour >= 18 && hour < 23){
      return Strings.goodEvening.tr();
    }
    else return Strings.welcomeBack.tr();
  }



  Future<void> showLanguageChangeDialog(BuildContext context) async {
    // SharedPreferences preferences = GetIt.instance();

    final preferences = await SharedPreferences.getInstance();

    var isArabicLang = preferences.getBool('isArabic') ?? false;

    // context.locale.languageCode == 'ar' ?
    // 'language_en'.tr() : 'language_ar'.tr();


    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child:
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Row(
                  children: [
                    Icon(Icons.language, color: lightGray, size: 24),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        Strings.changeLanguage.tr(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24),

                // English Option
                _buildLanguageOption(
                  context: context,
                  flag: '🇺🇸',
                  label: 'English',
                  isSelected: !isArabicLang,
                  onTap: () async {
                    Navigator.of(context).pop();
                    await preferences.setBool('isArabic', false);
                    if (context.mounted) {
                      await context.setLocale(const Locale('en'));
                      setState(() {});
                    }
                  },
                ),

                const SizedBox(height: 12),

                // Arabic Option
                _buildLanguageOption(
                  context: context,
                  flag: '🇸🇦',
                  label: 'العربية',
                  isSelected: isArabicLang,
                  onTap: () async {
                    Navigator.of(context).pop();
                    await preferences.setBool('isArabic', true);
                    if (context.mounted) {
                      await context.setLocale(const Locale('ar'));
                      setState(() {});
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption({
    required BuildContext context,
    required String flag,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? colorPrimary.withOpacity(0.3) : Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? colorPrimaryDark : Colors.transparent,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              // Flag emoji
              Text(
                flag,
                style: TextStyle(fontSize: 32),
              ),
              SizedBox(width: 16),

              // Label
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: Colors.black87,
                  ),
                ),
              ),

              // Check icon
              if (isSelected)
                Icon(Icons.check_circle, color: Colors.green, size: 24)
              else
                Icon(Icons.radio_button_unchecked, color: Colors.grey.shade400, size: 24),
            ],
          ),
        ),
      ),
    );
  }

  /// Returns a translated description that accurately reflects what was detected.
  String _descriptionText(Detection ui) {
    final labels = ui.labelsCsv
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty && s != 'none')
        .toSet();

    final hasFireOrSmoke =
        labels.contains('fire') || labels.contains('smoke');
    final hasHuman = labels.contains('human');

    if (hasFireOrSmoke) {
      return 'home_fire_line'.tr();
    } else if (hasHuman) {
      return 'tts_human'.tr();
    }
    return 'home_no_fire'.tr();
  }

  /// Translates a comma-separated raw label string into the app's current locale.
  /// e.g. "human,fire" → "إنسان، حريق"
  String _translateLabels(String csv) {
    const Map<String, String> keyMap = {
      'human': Strings.human,
      'fire': Strings.fire,
      'smoke': Strings.smoke,
    };
    final separator = context.locale.languageCode == 'ar' ? '، ' : ', ';
    return csv
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .map((s) => keyMap.containsKey(s) ? keyMap[s]!.tr() : s)
        .join(separator);
  }


}
