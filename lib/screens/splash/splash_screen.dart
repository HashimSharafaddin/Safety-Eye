import 'dart:async';
import 'package:lottie/lottie.dart';
import 'package:safety_eye/config/colors.dart';
import 'package:safety_eye/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:safety_eye/screens/splash/select_language_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/app_dimensions.dart';


class SplashScreen extends StatefulWidget {
  final SharedPreferences prefs;
  const SplashScreen({super.key, required this.prefs});
  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;


  void _navigateToHome(String userNAme) async {
   await Navigator.push(context, MaterialPageRoute(builder: (context) => HomeScreen(userName: userNAme),));
  }


  void _navigateToOnboarding() async {
   await Navigator.push(context, MaterialPageRoute(builder: (context) =>  SelectLanguageScreen (prefs: widget.prefs,)));
  }



  @override
  void initState() {
    super.initState();

    _startLoop();


    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true); // Loops continuously back and forth

    // 2. Fade: Drops to 50% opacity, then back to 100%
    _fadeAnimation = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.ease),
    );

    // 3. Slide: Moves slightly left (-0.02) and right (0.02)
    _slideAnimation = Tween<Offset>(
      begin: const Offset(-0.02, 0.0),
      end: const Offset(0.02, 0.0),
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );



    final userName = widget.prefs.getString('userName');
    var hasSeenOnboarding = widget.prefs.getBool('hasSeenOnboarding') ?? false;

    Timer(const Duration(seconds: 3), () {
      if(!mounted) return;
      if (hasSeenOnboarding && userName != null) {
        _navigateToHome(userName);
      }
      else {
        _navigateToOnboarding();
      }
    });

  }


  @override
  void dispose() {
    _controller.dispose();
    super.dispose();

  }


  double _opacity = 1.0;

  void _startLoop() {
    Future.delayed(Duration(milliseconds: 400), () {
      if (mounted) {
        setState(() {
          _opacity = _opacity == 1.0 ? 0.1 : 1.0;
        });
        _startLoop(); // Recursive call to keep it going
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return
      Scaffold(
          backgroundColor: colorPrimary,
          body:
          SafeArea(
              child:
              Stack(
                alignment: Alignment.center,
                children: [



                  Positioned(bottom: 0.000000001, left: 0, right: 0,
                    child:
                    AnimatedOpacity(
                      curve: Curves.bounceIn,
                      opacity: _opacity,
                      duration: const Duration(milliseconds: 500),
                    child:
                    SlideTransition(
                      position: _slideAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Container(
                          width: double.infinity,
                          child : Image.asset('assets/images/fire_flame_new.png',
                          ),
                      ),
                    ),
                    ),

                    ),
                  ),


                  Center(
                        child:
                        Container(
                          padding: EdgeInsets.all(5),

                          height: Dimensions.getWidth(context, 60),
                          child :

                          Lottie.asset('assets/lottie/logo_animation.json', // Path to your Lottie JSON file
                            width: Dimensions.getWidth(context, 60),
                            fit: BoxFit.cover,
                            repeat: false,
                            reverse: false,
                            animate: true,
                          ),
                        ),

                    ),


                ],
              )
          )

      );
  }
}
