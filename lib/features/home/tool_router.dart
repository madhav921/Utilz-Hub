import 'package:flutter/material.dart';
import '../../core/models/tool_category.dart';
import '../../core/services/history_service.dart';
import '../../core/widgets/tool_context.dart';

// ── Existing calculator screens ──────────────────────────
import '../calculators/gst_calculator_screen.dart';
import '../calculators/emi_calculator_screen.dart';
import '../calculators/percentage_calculator_screen.dart';
import '../calculators/discount_calculator_screen.dart';
import '../calculators/tip_calculator_screen.dart';
import '../calculators/simple_interest_calculator_screen.dart';
import '../calculators/compound_interest_calculator_screen.dart';
import '../calculators/sip_calculator_screen.dart';
import '../calculators/bmi_calculator_screen.dart';
import '../calculators/age_calculator_screen.dart';

// ── New calculator screens ───────────────────────────────
import '../calculators/bill_splitter_screen.dart';
import '../calculators/fuel_cost_screen.dart';
import '../calculators/fd_rd_screen.dart';
import '../calculators/loan_compare_screen.dart';
import '../calculators/profit_loss_screen.dart';
import '../calculators/markup_margin_screen.dart';
import '../calculators/break_even_screen.dart';
import '../calculators/unit_price_screen.dart';
import '../calculators/ratio_screen.dart';
import '../calculators/number_base_screen.dart';
import '../calculators/scientific_notation_screen.dart';
import '../calculators/circle_screen.dart';
import '../calculators/triangle_screen.dart';
import '../calculators/rectangle_screen.dart';
import '../calculators/volume_3d_screen.dart';
import '../calculators/date_difference_screen.dart';
import '../calculators/work_hours_screen.dart';
import '../calculators/countdown_screen.dart';

// ── Unit converter ───────────────────────────────────────
import '../converters/converter_screen.dart';

// ── New tool screens (Math / Education) ──────────────────
import '../calculators/number_compare_screen.dart';
import '../calculators/counting_helper_screen.dart';
import '../calculators/addition_subtraction_screen.dart';
import '../calculators/fraction_decimal_screen.dart';
import '../calculators/speed_distance_time_screen.dart';
import '../calculators/gpa_cgpa_screen.dart';

// ── New tool screens (Converters / Time) ─────────────────
import '../converters/angle_converter_screen.dart';
import '../calculators/timestamp_converter_screen.dart';

// ── New tool screens (Finance / Business) ────────────────
import '../calculators/depreciation_screen.dart';
import '../calculators/salary_breakup_screen.dart';
import '../calculators/tax_estimator_screen.dart';
import '../calculators/stamp_duty_screen.dart';
import '../calculators/penalty_calculator_screen.dart';

// ── New tool screens (Real Estate & Vehicle) ─────────
import '../calculators/vehicle_cost_screen.dart';
import '../calculators/flat_buying_screen.dart';
import '../calculators/rent_calculator_screen.dart';

// ── New tool screens (Health) ────────────────────────────
import '../calculators/bsa_calculator_screen.dart';
import '../calculators/dosage_calculator_screen.dart';
import '../calculators/heart_rate_zones_screen.dart';
import '../calculators/fluid_intake_screen.dart';

// ── New tool screens (Engineering) ───────────────────────
import '../calculators/pipe_flow_screen.dart';
import '../calculators/tank_capacity_screen.dart';
import '../calculators/wood_volume_screen.dart';
import '../calculators/material_estimator_screen.dart';
import '../calculators/wastage_calculator_screen.dart';
import '../calculators/load_calculator_screen.dart';
import '../calculators/efficiency_calculator_screen.dart';
import '../calculators/ohms_law_screen.dart';
import '../calculators/wire_gauge_screen.dart';
import '../calculators/slope_calculator_screen.dart';

// ── New tool screens (Digital) ───────────────────────────
import '../calculators/color_converter_screen.dart';
import '../calculators/screen_dpi_screen.dart';
import '../calculators/file_size_estimator_screen.dart';

// ── New tool screens (v2.1) ──────────────────────────────
import '../calculators/roi_calculator_screen.dart';
import '../calculators/loan_prepayment_screen.dart';
import '../calculators/inflation_calculator_screen.dart';
import '../calculators/currency_denomination_screen.dart';
import '../converters/fuel_efficiency_screen.dart';
import '../calculators/ideal_body_weight_screen.dart';
import '../calculators/base64_encoder_screen.dart';
import '../calculators/unit_cost_area_screen.dart';
import '../calculators/loan_eligibility_screen.dart';
import '../calculators/time_complexity_screen.dart';

// ── Student tools ────────────────────────────────────────
import '../student/attendance_screen.dart';
import '../student/constants_screen.dart';
import '../student/equation_solver_screen.dart';
import '../student/formula_builder_screen.dart';
import '../student/marks_grades_screen.dart';
import '../student/matrix_screen.dart';
import '../student/number_tools_screen.dart';
import '../student/periodic_table_screen.dart';
import '../student/scientific_calculator_screen.dart';
import '../student/statistics_screen.dart';
import '../student/study_timer_screen.dart';

/// Central router that maps [Tool.id] to its screen widget.
///
/// Keeps all navigation in one place for easy debugging.
class ToolRouter {
  /// Opens [tool], remembering it in "Recent".
  static Future<void> open(BuildContext context, Tool tool) {
    RecentToolsService.add(tool.id);
    final cat = categoryForTool(tool.id);
    return Navigator.of(context).push(
      MaterialPageRoute(
        settings: RouteSettings(name: '/tool/${tool.id}'),
        builder: (_) => getScreen(tool, cat?.color ?? const Color(0xFF4F46E5)),
      ),
    );
  }

  /// Opens a tool by id (used by shortcuts, history and recents).
  static Future<void> openById(BuildContext context, String toolId) async {
    final tool = allToolsById[toolId];
    if (tool != null) await open(context, tool);
  }

  /// The screen for [tool], wrapped in a [ToolContext].
  static Widget getScreen(Tool tool, Color color) {
    final cat = categoryForTool(tool.id);
    return ToolContext(
      toolId: tool.id,
      toolName: tool.name,
      categoryName: cat?.name ?? '',
      child: _screen(tool, color),
    );
  }

  static Widget _screen(Tool tool, Color color) {
    switch (tool.id) {
      // ── Student ─────────────────────────────────────────
      case 'scientific_calculator':
        return const ScientificCalculatorScreen();
      case 'attendance':
        return AttendanceScreen(categoryColor: color);
      case 'marks_grades':
        return MarksGradesScreen(categoryColor: color);
      case 'equation_solver':
        return EquationSolverScreen(categoryColor: color);
      case 'statistics':
        return StatisticsScreen(categoryColor: color);
      case 'matrix':
        return MatrixScreen(categoryColor: color);
      case 'number_tools':
        return NumberToolsScreen(categoryColor: color);
      case 'study_timer':
        return StudyTimerScreen(categoryColor: color);
      case 'periodic_table':
        return PeriodicTableScreen(categoryColor: color);
      case 'physics_constants':
        return ConstantsScreen(categoryColor: color);
      case 'formula_builder':
        return FormulaBuilderScreen(categoryColor: color);
      case 'time_complexity':
        return TimeComplexityScreen(categoryColor: color);

      // ── Everyday Essentials ─────────────────────────────
      case 'discount':
        return DiscountCalculatorScreen(categoryColor: color);
      case 'tip':
        return TipCalculatorScreen(categoryColor: color);
      case 'bill_splitter':
        return BillSplitterScreen(categoryColor: color);
      case 'fuel_cost':
        return FuelCostScreen(categoryColor: color);
      case 'age':
        return AgeCalculatorScreen(categoryColor: color);
      case 'bmi':
        return BMICalculatorScreen(categoryColor: color);

      // ── Finance & Loans ─────────────────────────────────
      case 'emi':
        return EMICalculatorScreen(categoryColor: color);
      case 'simple_interest':
        return SimpleInterestCalculatorScreen(categoryColor: color);
      case 'compound_interest':
        return CompoundInterestCalculatorScreen(categoryColor: color);
      case 'sip':
        return SIPCalculatorScreen(categoryColor: color);
      case 'fd_rd':
        return FdRdScreen(categoryColor: color);
      case 'loan_compare':
        return LoanCompareScreen(categoryColor: color);
      case 'loan_prepayment':
        return LoanPrepaymentScreen(categoryColor: color);
      case 'inflation_calculator':
        return InflationCalculatorScreen(categoryColor: color);
      case 'currency_denomination':
        return CurrencyDenominationScreen(categoryColor: color);

      // ── Business & Tax ──────────────────────────────────
      case 'gst':
        return GSTCalculatorScreen(categoryColor: color);
      case 'profit_loss':
        return ProfitLossScreen(categoryColor: color);
      case 'markup_margin':
        return MarkupMarginScreen(categoryColor: color);
      case 'break_even':
        return BreakEvenScreen(categoryColor: color);
      case 'unit_price':
        return UnitPriceScreen(categoryColor: color);
      case 'roi_calculator':
        return RoiCalculatorScreen(categoryColor: color);

      // ── Math & Numbers ──────────────────────────────────
      case 'percentage':
        return PercentageCalculatorScreen(
          categoryColor: color,
          mode: PercentageMode.basic,
        );
      case 'percentage_change':
        return PercentageCalculatorScreen(
          categoryColor: color,
          mode: PercentageMode.change,
        );
      case 'ratio':
        return RatioScreen(categoryColor: color);
      case 'number_base':
        return NumberBaseScreen(categoryColor: color);
      case 'scientific_notation':
        return ScientificNotationScreen(categoryColor: color);

      // ── Unit Converters ─────────────────────────────────
      case 'length':
      case 'weight':
      case 'temperature':
      case 'area':
      case 'volume':
      case 'speed':
      case 'pressure':
      case 'energy':
      case 'power':
      case 'data_storage':
        return ConverterScreen(categoryId: tool.id);
      case 'time_unit':
        return ConverterScreen(categoryId: 'time');

      // ── Geometry ────────────────────────────────────────
      case 'circle':
        return CircleScreen(categoryColor: color);
      case 'triangle':
        return TriangleScreen(categoryColor: color);
      case 'rectangle':
        return RectangleScreen(categoryColor: color);
      case 'volume_3d':
        return Volume3DScreen(categoryColor: color);

      // ── Time & Date ─────────────────────────────────────
      case 'date_difference':
        return DateDifferenceScreen(categoryColor: color);
      case 'work_hours':
        return WorkHoursScreen(categoryColor: color);
      case 'countdown':
        return CountdownScreen(categoryColor: color);

      // ── Math / Education (new) ──────────────────────────
      case 'fraction_decimal':
        return FractionDecimalScreen(categoryColor: color);
      case 'number_compare':
        return NumberCompareScreen(categoryColor: color);
      case 'addition_subtraction':
        return AdditionSubtractionScreen(categoryColor: color);
      case 'counting_helper':
        return CountingHelperScreen(categoryColor: color);
      case 'speed_distance_time':
        return SpeedDistanceTimeScreen(categoryColor: color);
      case 'gpa_cgpa':
        return GpaCgpaScreen(categoryColor: color);

      // ── Converters / Time (new) ─────────────────────────
      case 'angle_converter':
        return AngleConverterScreen(categoryColor: color);
      case 'fuel_efficiency':
        return FuelEfficiencyScreen(categoryColor: color);
      case 'timestamp_converter':
        return TimestampConverterScreen(categoryColor: color);

      // ── Finance / Business (new) ────────────────────────
      case 'depreciation':
        return DepreciationScreen(categoryColor: color);
      case 'salary_breakup':
        return SalaryBreakupScreen(categoryColor: color);
      case 'tax_estimator':
        return TaxEstimatorScreen(categoryColor: color);
      case 'stamp_duty':
        return StampDutyScreen(categoryColor: color);
      case 'penalty_calculator':
        return PenaltyCalculatorScreen(categoryColor: color);

      // ── Real Estate & Vehicle (new) ─────────────
      case 'vehicle_cost':
        return VehicleCostScreen(categoryColor: color);
      case 'flat_buying':
        return FlatBuyingScreen(categoryColor: color);
      case 'rent_calculator':
        return RentCalculatorScreen(categoryColor: color);
      case 'unit_cost_area':
        return UnitCostAreaScreen(categoryColor: color);
      case 'loan_eligibility':
        return LoanEligibilityScreen(categoryColor: color);

      // ── Health (new) ────────────────────────────────────
      case 'bsa_calculator':
        return BsaCalculatorScreen(categoryColor: color);
      case 'dosage_calculator':
        return DosageCalculatorScreen(categoryColor: color);
      case 'heart_rate_zones':
        return HeartRateZonesScreen(categoryColor: color);
      case 'fluid_intake':
        return FluidIntakeScreen(categoryColor: color);
      case 'ideal_body_weight':
        return IdealBodyWeightScreen(categoryColor: color);

      // ── Engineering (new) ───────────────────────────────
      case 'pipe_flow':
        return PipeFlowScreen(categoryColor: color);
      case 'tank_capacity':
        return TankCapacityScreen(categoryColor: color);
      case 'wood_volume':
        return WoodVolumeScreen(categoryColor: color);
      case 'material_estimator':
        return MaterialEstimatorScreen(categoryColor: color);
      case 'wastage_calculator':
        return WastageCalculatorScreen(categoryColor: color);
      case 'load_calculator':
        return LoadCalculatorScreen(categoryColor: color);
      case 'efficiency_calculator':
        return EfficiencyCalculatorScreen(categoryColor: color);
      case 'ohms_law':
        return OhmsLawScreen(categoryColor: color);
      case 'wire_gauge':
        return WireGaugeScreen(categoryColor: color);
      case 'slope_calculator':
        return SlopeCalculatorScreen(categoryColor: color);

      // ── Geometry (new) ──────────────────────────────────

      // ── Digital Tools (new) ─────────────────────────────
      case 'color_converter':
        return ColorConverterScreen(categoryColor: color);
      case 'screen_dpi':
        return ScreenDpiScreen(categoryColor: color);
      case 'file_size_estimator':
        return FileSizeEstimatorScreen(categoryColor: color);
      case 'base64_encoder':
        return Base64EncoderScreen(categoryColor: color);

      default:
        return _UnknownToolScreen(tool: tool, color: color);
    }
  }
}

class _UnknownToolScreen extends StatelessWidget {
  final Tool tool;
  final Color color;

  const _UnknownToolScreen({required this.tool, required this.color});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tool.name)),
      body: Center(
        child: Text('Tool "${tool.id}" not found.',
            style: const TextStyle(fontSize: 18)),
      ),
    );
  }
}
