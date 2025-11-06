import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:phonepe_payment_sdk/phonepe_payment_sdk.dart';

class PhonePeServiceUtil {
  static final PhonePeServiceUtil _instance = PhonePeServiceUtil._internal();

  factory PhonePeServiceUtil() {
    return _instance;
  }

  PhonePeServiceUtil._internal();

  String _environment = 'SANDBOX';
  String _merchantId = '';
  String _flowId = '';
  String _appSchema = '';
  bool _enableLogs = true;

  Function(String)? onTransactionSuccess;
  Function(String)? onTransactionError;
  Function(String)? onTransactionCancelled;
  Function(String)? onSDKInitialized;
  Function(String)? onSDKInitializationError;

  Future<void> initializeSDK({
    required String merchantId,
    required String flowId,
    String environment = 'PRODUCTION',
    String appSchema = '',
    bool enableLogs = true,
  }) async {
    _merchantId = merchantId;
    _flowId = flowId;
    _environment = environment;
    _appSchema = appSchema;
    _enableLogs = enableLogs;

    log(
      "Initializing PhonePe SDK: merchantId=$_merchantId, env=$_environment, flowId=$_flowId, appSchema=$_appSchema",
    );

    try {
      final isInitialized = await PhonePePaymentSdk.init(
        _environment,
        _merchantId,
        _flowId,
        _enableLogs,
      );
      log("PhonePe SDK init() response: $isInitialized");

      if (isInitialized) {
        onSDKInitialized?.call('PhonePe SDK Initialized');
        log("PhonePe SDK initialized successfully.");
      } else {
        onSDKInitializationError?.call('Failed to initialize PhonePe SDK');
        log("PhonePe SDK initialization failed.");
      }
    } catch (error, st) {
      log("Error initializing PhonePe SDK: $error");
      log("Stack Trace: $st");
      onSDKInitializationError?.call(_handleError(error));
    }
  }

  Future<void> startTransaction(String request) async {
    log("Starting PhonePe Transaction...");
    log("Transaction Raw Request: $request");

    try {
      final response = await PhonePePaymentSdk.startTransaction(
        request,
        _appSchema,
      );

      log("PhonePe Transaction Response: $response");

      if (response != null) {
        final status = response['status'].toString();
        final error = response['error'].toString();

        log("Transaction Status: $status");
        log("Transaction Error: $error");

        if (status == 'SUCCESS') {
          log("Transaction Success!");
          onTransactionSuccess?.call('Transaction Successful');
        } else {
          log("Transaction Failed: Status=$status, Error=$error");
          onTransactionError?.call(
            'Transaction Failed - Status: $status, Error: $error',
          );
        }
      } else {
        log("Transaction returned null response.");
        onTransactionError?.call('Transaction Incomplete');
      }
    } catch (error, st) {
      log("Error in startTransaction: $error");
      log("Stack Trace: $st");
      onTransactionError?.call(_handleError(error));
    }
  }

  Future<List<String>> getInstalledUpiApps() async {
    log("Checking installed UPI apps...");
    try {
      if (Platform.isAndroid) {
        final apps = await PhonePePaymentSdk.getUpiAppsForAndroid();
        log("Installed UPI Apps (Android): $apps");

        if (apps != null) {
          final List<dynamic> decodedApps = json.decode(apps);
          return decodedApps
              .map((app) => app['applicationName'].toString())
              .toList();
        }
      } else {
        final apps = await PhonePePaymentSdk.getInstalledUpiAppsForiOS();
        log("Installed UPI Apps (iOS): $apps");
        return apps?.whereType<String>().toList() ?? [];
      }
    } catch (error, st) {
      log("Error getting installed UPI apps: $error");
      log("Stack Trace: $st");
    }
    return [];
  }

  Future<bool> isPhonePeInstalled() async {
    log("Checking if PhonePe is installed...");
    try {
      final apps = await getInstalledUpiApps();
      final isInstalled = apps.any(
        (app) => app.toUpperCase().contains('PHONEPE'),
      );
      log("Is PhonePe Installed: $isInstalled");
      return isInstalled;
    } catch (error, st) {
      log("Error checking PhonePe installation: $error");
      log("Stack Trace: $st");
      return false;
    }
  }

  String _handleError(dynamic error) {
    log("Handling PhonePe Error: $error");
    if (error is Exception) {
      return error.toString();
    }
    return error.toString();
  }
}
