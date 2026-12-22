// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/utils/app_const.dart';
import 'package:opennutritracker/core/utils/off_const.dart';
import 'package:opennutritracker/core/utils/ont_http_client.dart';
import 'package:opennutritracker/physiqueos/features/diet/domain/dairy_check.dart';

/// Asks Open Food Facts about one product's ingredients. Upstream's product
/// request does not fetch them. Called for a product the user opens, never for
/// a list of results.
class OffDairyDataSource {
  static const _timeout = Duration(seconds: 15);

  /// How long to stay quiet after a refusal or an outage.
  static const _pause = Duration(minutes: 5);

  static final _log = Logger('OffDairyDataSource');

  final http.Client Function() _client;
  final Future<String> Function() _userAgent;
  final DateTime Function() _now;
  DateTime? _pausedUntil;

  OffDairyDataSource({
    http.Client Function()? client,
    Future<String> Function()? userAgent,
    DateTime Function()? now,
  }) : _client = client ?? http.Client.new,
       _userAgent = userAgent ?? AppConst.getUserAgentString,
       _now = now ?? DateTime.now;

  /// Null when there was no answer, so it can be asked again later.
  Future<DairyStatus?> fetch(String barcode) async {
    if (_pausedUntil?.isAfter(_now()) ?? false) return null;
    final client = _client();
    try {
      final response = await ONTHttpClient(await _userAgent(), client)
          .get(
            Uri.parse(OFFConst.offWebsiteUrl).replace(
              pathSegments: ['api', 'v2', 'product', barcode],
              queryParameters: {
                'fields':
                    'allergens_tags,traces_tags,ingredients_tags,'
                    'ingredients_analysis_tags,unknown_ingredients_n',
              },
            ),
          )
          .timeout(_timeout);
      if (response.statusCode == OFFConst.offProductNotFoundCode) {
        return DairyStatus.unknown;
      }
      if (response.statusCode != OFFConst.offHttpSuccessCode) {
        throw http.ClientException('HTTP ${response.statusCode}');
      }
      final product =
          (jsonDecode(response.body) as Map<String, dynamic>)['product'];
      return product is Map<String, dynamic>
          ? dairyFromOffProduct(product) ?? DairyStatus.unknown
          : DairyStatus.unknown;
    } on Object catch (e) {
      _log.info('No ingredients from Open Food Facts: $e');
      _pausedUntil = _now().add(_pause);
      return null;
    } finally {
      client.close();
    }
  }
}
