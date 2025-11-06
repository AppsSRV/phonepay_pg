import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:phonepay_gateway/phone_pay.dart';
import 'package:http/http.dart' as http;

class PaymentScreen extends StatefulWidget {
  @override
  _PaymentScreenState createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final PhonePeServiceUtil _phonePeService = PhonePeServiceUtil();
  bool _isLoading = false;
  String? result;
  String token = "";
  String orderOD = "";
  String merchantId = "M22UDB7K8JX4F";

  @override
  void initState() {
    super.initState();
    _initializePhonePe();
  }

  Future<void> _initializePhonePe() async {
    log("Initializing PhonePe SDK...");
    try {
      await _phonePeService.initializeSDK(
        merchantId: merchantId,
        flowId: "YADHU1234",
        environment: 'PRODUCTION',
        appSchema: 'flutter/ios',
        enableLogs: true,
      );
      log("PhonePe SDK initialization completed.");
    } catch (e) {
      log("Error initializing PhonePe SDK: $e");
    }

    _phonePeService.onTransactionSuccess = (message) {
      log("Transaction Success Callback: $message");
      setState(() => _isLoading = false);
    };

    _phonePeService.onTransactionError = (error) {
      log("Transaction Error Callback: $error");
      setState(() => _isLoading = false);
    };
  }

  Future<void> _initiatePayment() async {
    setState(() => _isLoading = true);
    try {
      final Map<String, dynamic> payload = {
        "orderId": orderOD,
        "merchantId": merchantId,
        "token": token,
        "paymentMode": {"type": "PAY_PAGE"},
      };

      log("Constructed Payment Payload: ${jsonEncode(payload)}");

      await _phonePeService.startTransaction(jsonEncode(payload));
    } catch (e, st) {
      log("Error initiating payment: $e");
      log("Stack Trace: $st");
      setState(() => _isLoading = false);
    }
  }

  Future<void> fetchTokenAndOrder() async {
    final String apiUrl =
        "https://crmapi.indianaglobalteachers.com/getSubscription/order";

    log("Fetching Token and Order from $apiUrl");

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        body: jsonEncode({
          "packageId": "PCKG0043",
          "institue": "68ae8a5000d210345fe6c19f",
          "app": 1,
          "appLogin": 1,
        }),
        headers: {
          "x-access-token":
              "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJfaWQiOiI4NjA2NDYyNjA5Iiwic3RhdHVzIjowLCJpYXQiOjE3NjIzMTk5ODUsImV4cCI6MTc2MzE4Mzk4NX0.xZCmPlmLQhJhYJYamyyA7vggf7ml7CVtcMHOOW2dARQ",
          "Content-Type": "application/json",
        },
      );

      log("Token API Response Status: ${response.statusCode}");
      log("Token API Response Body: ${response.body}");

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        if (data['success'] == true && data['data'] != null) {
          setState(() {
            token = data['data']['token'];
            orderOD = data['data']['order_id'];
            result = 'Token and Order ID fetched successfully!';
          });

          log("Token Fetched: $token");
          log("Order ID Fetched: $orderOD");
        } else {
          setState(() {
            result = 'API responded but no data found';
          });
          log("API responded but no data found. Full Response: $data");
        }
      } else {
        setState(() {
          result = 'API call failed with status: ${response.statusCode}';
        });
        log("Token API failed: ${response.statusCode}");
      }
    } catch (e, st) {
      setState(() {
        result = 'Error fetching token/order: $e';
      });
      log("Error fetching token/order: $e");
      log("Stack Trace: $st");
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: fetchTokenAndOrder,
                child: const Text('Get Token & Order ID'),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _initiatePayment,
                      child: const Text('Start Transaction'),
                    ),
                  ),
                  const SizedBox(width: 5.0),
                ],
              ),
              const SizedBox(height: 10),
              Text("Result: \n $result"),
              const SizedBox(height: 10),
              if (_isLoading) const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
