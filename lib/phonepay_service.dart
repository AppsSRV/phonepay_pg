import 'package:flutter/material.dart';
import 'package:phonepe_payment_sdk/phonepe_payment_sdk.dart';

class PhonePeExample extends StatefulWidget {
  const PhonePeExample({Key? key}) : super(key: key);

  @override
  State<PhonePeExample> createState() => _PhonePeExampleState();
}

class _PhonePeExampleState extends State<PhonePeExample> {
  String result = '';
  final environment = "SANDBOX"; // or "PRODUCTION"
  final merchantId = "YOUR_MERCHANT_ID";
  final flowId = "USER123FLOW"; // user specific ID
  final enableLogs = true;

  @override
  void initState() {
    super.initState();
    initPhonePe();
  }

  Future<void> initPhonePe() async {
    try {
      bool isInitialized = await PhonePePaymentSdk.init(
        environment,
        merchantId,
        flowId,
        enableLogs,
      );
      setState(() {
        result = "PhonePe SDK Initialized: $isInitialized";
      });
    } catch (error) {
      setState(() {
        result = "Error initializing SDK: $error";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PhonePe Payment')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(result),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: startTransaction,
              child: const Text("Start Payment"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> startTransaction() async {
    try {
      // 🧠 Step 1: Construct the request
      // This should match your backend order info
      final requestBody = {
        "merchantId": merchantId,
        "transactionId": "TXN_${DateTime.now().millisecondsSinceEpoch}",
        "amount": 1000, // in paise (₹10)
        "merchantUserId": "USER123",
        "callbackUrl": "https://yourbackend.com/payment/callback",
        "mobileNumber": "9999999999",
        "paymentInstrument": {"type": "PAY_PAGE"},
      };

      // 🧠 Step 2: Convert request to Base64 + checksum (usually done on backend)
      // You’ll receive these two from your backend API:
      final base64Request = "<YOUR_BASE64_BODY_FROM_BACKEND>";
      final checksum = "<YOUR_CHECKSUM_FROM_BACKEND>";

      // Combine them for PhonePe’s expected payload
      final request = {
        "merchantId": merchantId,
        "checksum": checksum,
        "request": base64Request,
      };

      // 🧠 Step 3: Start Transaction
      Map<dynamic, dynamic>? response =
          await PhonePePaymentSdk.startTransaction(
            request.toString(), // Request JSON as string
            "yourapp://phonpe", // iOS custom scheme; ignored on Android
          );

      if (response != null) {
        final status = response['status'].toString();
        final error = response['error'].toString();

        if (status == 'SUCCESS') {
          setState(() {
            result = "✅ Payment Success!";
          });
        } else {
          setState(() {
            result = "❌ Payment Failed — $error";
          });
        }
      } else {
        setState(() {
          result = "⚠️ Transaction Incomplete";
        });
      }
    } catch (error) {
      setState(() {
        result = "Exception during payment: $error";
      });
    }
  }
}
