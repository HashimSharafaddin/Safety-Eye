import 'package:easy_localization/easy_localization.dart';
import 'package:safety_eye/config/colors.dart';
import 'package:flutter/material.dart';
import 'package:safety_eye/utils/common_themes.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_dimensions.dart';
import '../../config/strings.dart';
import '../onboarding/onboarding_screen.dart';


class SelectLanguageScreen extends StatefulWidget {

  final SharedPreferences prefs;
  const SelectLanguageScreen({super.key, required this.prefs});
  @override
  SelectLanguageScreenState createState() => SelectLanguageScreenState();

}

class SelectLanguageScreenState extends State<SelectLanguageScreen> with SingleTickerProviderStateMixin {




  void _navigateToOnboarding() async {
   await Navigator.push(context, MaterialPageRoute(builder: (context) => const OnboardingScreen()));
  }



  @override
  void initState() {
    super.initState();
  }


  bool isArabicSelected = false;

  @override
  Widget build(BuildContext context) {
    return
      Scaffold(
          backgroundColor: colorPrimary,
          body:
          SafeArea(child:
          Column(
                    children: [



                      Padding(
                        padding: EdgeInsetsGeometry.symmetric(horizontal: 15, vertical: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [


                            // Text(
                            //   Strings.welcomeTitle.tr(),
                            //   style: cairoBold.copyWith(fontSize: 20, color: Colors.black87,),
                            // ),

                             Container(
                               padding: EdgeInsets.all(5),
                               height: Dimensions.getWidth(context, 30),
                               child : Image.asset('assets/images/logo.png',),
                             ),




                          ],
                        ),
                      ),


                      SizedBox(height: 20,),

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
                                Expanded(
                                  child: Text(
                                    'اختر اللغة',
                                    style: cairoBold.copyWith(fontSize: 18, color: Colors.black87,),
                                  ),
                                ),

                                SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    'Select Language',
                                    style: cairoBold.copyWith(fontSize: 18, color: Colors.black87,),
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
                              isSelected: !isArabicSelected,
                              onTap: () async {
                                setState(() {
                                  isArabicSelected = false;
                                });
                              },
                            ),

                            const SizedBox(height: 12),

                            // Arabic Option
                            _buildLanguageOption(
                              context: context,
                              flag: '🇸🇦',
                              label: 'العربية',
                              isSelected: isArabicSelected,
                              onTap: () async {
                                setState(() {isArabicSelected = true;});
                              },
                            ),


                            const SizedBox(height: 20),



                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: () async {

                                  if(isArabicSelected){
                                    await widget.prefs.setBool('isArabic', true);
                                  } else {
                                    await widget.prefs.setBool('isArabic', false);
                                  }

                                  var locale = isArabicSelected ? Locale('ar') : Locale('en');

                                  if (context.mounted) {
                                    await context.setLocale(locale);
                                    _navigateToOnboarding();
                                  }

                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: safetyOrange,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(
                                  Strings.welcomeContinue.tr(),
                                  style: cairoBold.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),

                          ],
                        ),
                      ),


                    ],
                  )
          )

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


}
