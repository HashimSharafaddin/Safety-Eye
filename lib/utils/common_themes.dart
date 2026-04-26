import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../config/app_dimensions.dart';
import '../config/constants.dart';

List<BoxShadow> getShadow(Color color) {
  return [
    BoxShadow(
      blurStyle: BlurStyle.normal,
      color: color.withOpacity(0.5),
      offset: const Offset(0, 5),
      blurRadius: 5,
      spreadRadius: 1,
    ),
  ];
}

List<BoxShadow> getCardShadow() {
  return [
    BoxShadow(
      color: Colors.black.withOpacity(0.05),
      blurRadius: 8,
      offset: Offset(0, 2),
      spreadRadius: 0,
    ),
  ];
}

List<BoxShadow> getElevatedCardShadow() {
  return [
    BoxShadow(
      color: Colors.black.withOpacity(0.08),
      blurRadius: 12,
      offset: Offset(0, 4),
      spreadRadius: 0,
    ),
  ];
}





List<BoxShadow> getBottomNavShadow() {
  return [
    BoxShadow(
      color: Colors.grey.withOpacity(0.2),
      blurRadius: 5,
      spreadRadius: 1.5,
      offset: Offset(5, 0), // changes position of shadow
    ),
  ];
}



final cairoRegular = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w400,
  fontSize: 14,
);

final cairoMedium = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w500,
  fontSize: 14,
);

final cairoBold = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w700,
  fontSize: 14,
);

final cairoBlack = TextStyle(
  fontFamily: AppConstants.fontFamily,
  fontWeight: FontWeight.w900,
  fontSize: 14,
);
