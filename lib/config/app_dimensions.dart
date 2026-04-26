
import 'package:flutter/material.dart';


class Dimensions {


  static const double smallText =8;
  static const double smallTextX =10;
  static const double mediumText =14;
  static const double mediumTextX =16;
  static const double largeText =20;
  static const double largeTextX =22;

  static const double paddingSizeExtraSmall = 5.0;
  static const double paddingSizeSmall = 10.0;
  static const double paddingSizeDefault = 15.0;
  static const double paddingSizeLarge = 20.0;
  static const double paddingSizeExtraLarge = 25.0;
  static const double paddingSizeExtremeLarge = 30.0;
  static const double paddingSizeExtraOverLarge = 35.0;

  static const double radiusSmall = 7.0;
  static const double radiusDefault = 14.0;
  static const double radiusLarge = 20.0;
  static const double radiusExtraLarge = 23.0;

  static const double webMaxWidth = 1170;
  static const int messageInputLength = 1000;



  static double getReportScreensHeight(BuildContext context){
    return MediaQuery.of(context).size.height;
  }



  static double getHeight(BuildContext context, double value){
    double ratio = value/100;
    return    MediaQuery.of(context).size.height*ratio;
  }


  static double getWidth(BuildContext context, double value){
    double ratio = value/100;
    return    MediaQuery.of(context).size.width*ratio;
  }

}
