import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../models/models.dart';

Color tableStatusColor(TableStatus status) {
  switch (status) {
    case TableStatus.available:
      return AppColors.tableAvailable;
    case TableStatus.occupied:
      return AppColors.tableOccupied;
    case TableStatus.reserved:
      return AppColors.tableReserved;
    case TableStatus.cleaning:
      return AppColors.tableCleaning;
  }
}

String tableStatusLabel(TableStatus status) {
  switch (status) {
    case TableStatus.available:
      return 'Available';
    case TableStatus.occupied:
      return 'Occupied';
    case TableStatus.reserved:
      return 'Reserved';
    case TableStatus.cleaning:
      return 'Cleaning';
  }
}
